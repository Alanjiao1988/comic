<#
.SYNOPSIS
  Idempotent private-origin health runbook for the comic-reader Azure stack.

.DESCRIPTION
  Validates the production security and routing baseline:

    1. Storage `publicNetworkAccess=Disabled`.
    2. Storage `allowSharedKeyAccess=false` and
       `allowBlobPublicAccess=false`.
    3. Azure Front Door uses the Premium tier.
    4. The configured static-website origin targets this Storage account's
       `web` endpoint through an Approved Private Link for group `web`.
    5. Storage reports at least one Approved private endpoint connection.
    6. The Front Door endpoint and its public HTTP route are healthy.

  `-Repair` is intentionally limited to safe operations: it may tighten the
  three Storage security properties above and re-enable the existing Front
  Door endpoint. It never enables Storage public access, upgrades Front Door,
  creates a Private Link, or approves a private endpoint. For architecture
  drift, use scripts/migrate-afd-private-link.ps1 with explicit operator and
  billing confirmation.

  Static website data-plane settings and the direct `web.core.windows.net`
  URL are not probed: direct origin access is expected to be unavailable from
  the public internet in this architecture. The ARM `primaryEndpoints.web`
  value is still required and the public Front Door URL is tested end to end.

.PARAMETER SubscriptionId
  Azure subscription containing the production resources. Passed explicitly
  to every Azure CLI call.

.PARAMETER OriginWebsiteUrl
  Retained only for compatibility with older callers. It is never probed or
  used as a recovery path because the origin must remain private.

.PARAMETER Repair
  Apply only security-tightening Storage changes and reversible Front Door
  endpoint re-enablement. Without this switch, the script is read-only.

.PARAMETER SkipHttpProbe
  Skip the public Front Door HTTP probes.

.PARAMETER PurgeFrontDoorOnRepair
  When a safe repair is applied, also purge the Front Door cache.
#>

[CmdletBinding()]
param(
  [string]$SubscriptionId        = 'efc6ab66-fa38-4648-be7e-d339a1181fc9',
  [string]$ResourceGroup         = 'comic',
  [string]$StorageAccountName    = 'comicreader199280',
  [string]$FrontDoorProfileName  = 'comicreader-afd',
  [string]$FrontDoorEndpointName = 'comicreader199280-cn',
  [string]$OriginGroupName       = 'static-web-origin-group',
  [string]$OriginName            = 'azure-static-website',
  [string]$FrontDoorUrl          = 'https://comicreader199280-cn-fwa9hjdpdpbkdpb0.b02.azurefd.net/',
  [string]$OriginWebsiteUrl      = 'https://comicreader199280.z7.web.core.windows.net/',
  [switch]$Repair,
  [switch]$SkipHttpProbe,
  [switch]$PurgeFrontDoorOnRepair
)

$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'

# ---------------------------------------------------------------------------
# Output helpers — single source of pass/warn/fail formatting.
# ---------------------------------------------------------------------------

$script:RunbookFindings = New-Object System.Collections.Generic.List[object]
$script:RunbookFailed   = $false
$script:NeedsAfdPurge   = $false

function Add-Finding {
  param(
    [Parameter(Mandatory)][ValidateSet('ok','warn','fixed','fail')] [string]$Severity,
    [Parameter(Mandatory)][string]$Check,
    [Parameter(Mandatory)][string]$Message
  )
  $script:RunbookFindings.Add([pscustomobject]@{
    Severity = $Severity
    Check    = $Check
    Message  = $Message
  }) | Out-Null
  switch ($Severity) {
    'ok'    { Write-Host "[ok]    $Check - $Message" -ForegroundColor Green }
    'warn'  { Write-Host "[warn]  $Check - $Message" -ForegroundColor Yellow }
    'fixed' { Write-Host "[fixed] $Check - $Message" -ForegroundColor Cyan }
    'fail'  { Write-Host "[fail]  $Check - $Message" -ForegroundColor Red; $script:RunbookFailed = $true }
  }
}

function Invoke-JsonAz {
  param([Parameter(Mandatory)][string[]]$Arguments)

  $raw = & az @Arguments --subscription $SubscriptionId --output json
  if ($LASTEXITCODE -ne 0) {
    throw "az command failed: az $($Arguments -join ' ')"
  }
  if ([string]::IsNullOrWhiteSpace($raw)) { return $null }
  return $raw | ConvertFrom-Json
}

function Invoke-AzMutation {
  param([Parameter(Mandatory)][string[]]$Arguments)

  & az @Arguments --subscription $SubscriptionId --output none
  if ($LASTEXITCODE -ne 0) {
    throw "az command failed: az $($Arguments -join ' ')"
  }
}

function Get-StorageState {
  Invoke-JsonAz @(
    'storage', 'account', 'show',
    '--name', $StorageAccountName,
    '--resource-group', $ResourceGroup
  )
}

# ---------------------------------------------------------------------------
# Storage account: private network + disabled legacy/public authentication.
# ---------------------------------------------------------------------------

function Test-StoragePrivateBaseline {
  param([bool]$Repair)

  $account = Get-StorageState
  $securityDrift = New-Object System.Collections.Generic.List[string]

  if ($account.publicNetworkAccess -ne 'Disabled') {
    Add-Finding -Severity ($Repair ? 'warn' : 'fail') -Check 'storage.publicNetworkAccess' `
      -Message "is '$($account.publicNetworkAccess)', expected 'Disabled'."
    $securityDrift.Add("publicNetworkAccess='$($account.publicNetworkAccess)'")
  } else {
    Add-Finding -Severity 'ok' -Check 'storage.publicNetworkAccess' -Message 'Disabled.'
  }

  if ($account.allowSharedKeyAccess -ne $false) {
    Add-Finding -Severity ($Repair ? 'warn' : 'fail') -Check 'storage.allowSharedKeyAccess' `
      -Message "is '$($account.allowSharedKeyAccess)', expected 'false'."
    $securityDrift.Add("allowSharedKeyAccess='$($account.allowSharedKeyAccess)'")
  } else {
    Add-Finding -Severity 'ok' -Check 'storage.allowSharedKeyAccess' -Message 'false.'
  }

  if ($account.allowBlobPublicAccess -ne $false) {
    Add-Finding -Severity ($Repair ? 'warn' : 'fail') -Check 'storage.allowBlobPublicAccess' `
      -Message "is '$($account.allowBlobPublicAccess)', expected 'false'."
    $securityDrift.Add("allowBlobPublicAccess='$($account.allowBlobPublicAccess)'")
  } else {
    Add-Finding -Severity 'ok' -Check 'storage.allowBlobPublicAccess' -Message 'false.'
  }

  if ($Repair -and $securityDrift.Count -gt 0) {
    try {
      Invoke-AzMutation @(
        'storage', 'account', 'update',
        '--name', $StorageAccountName,
        '--resource-group', $ResourceGroup,
        '--public-network-access', 'Disabled',
        '--allow-shared-key-access', 'false',
        '--allow-blob-public-access', 'false'
      )
    } catch {
      Add-Finding -Severity 'fail' -Check 'storage.security.repair' -Message $_.Exception.Message
      return $account
    }

    # A successful ARM request is not proof that the requested state won.
    $account = Get-StorageState
    $remainingDrift = New-Object System.Collections.Generic.List[string]
    if ($account.publicNetworkAccess -ne 'Disabled') {
      $remainingDrift.Add("publicNetworkAccess='$($account.publicNetworkAccess)'")
    }
    if ($account.allowSharedKeyAccess -ne $false) {
      $remainingDrift.Add("allowSharedKeyAccess='$($account.allowSharedKeyAccess)'")
    }
    if ($account.allowBlobPublicAccess -ne $false) {
      $remainingDrift.Add("allowBlobPublicAccess='$($account.allowBlobPublicAccess)'")
    }

    if ($remainingDrift.Count -gt 0) {
      Add-Finding -Severity 'fail' -Check 'storage.security.repair' `
        -Message "hardening request returned success but did not persist ($($remainingDrift -join ', ')). Public access was never enabled."
    } else {
      Add-Finding -Severity 'fixed' -Check 'storage.security' `
        -Message 'publicNetworkAccess=Disabled, allowSharedKeyAccess=false, allowBlobPublicAccess=false applied and verified.'
    }
  }

  if ([string]::IsNullOrWhiteSpace($account.primaryEndpoints.web)) {
    Add-Finding -Severity 'fail' -Check 'storage.staticEndpoint' `
      -Message 'primaryEndpoints.web is empty; enable the static website without opening public access.'
  } else {
    Add-Finding -Severity 'ok' -Check 'storage.staticEndpoint' -Message $account.primaryEndpoints.web
  }

  $approvedConnections = @(
    $account.privateEndpointConnections |
      Where-Object {
        $_.privateLinkServiceConnectionState.status -eq 'Approved' -and
        $_.provisioningState -eq 'Succeeded'
      }
  )
  if ($approvedConnections.Count -lt 1) {
    Add-Finding -Severity 'fail' -Check 'storage.privateEndpointConnections' `
      -Message 'no Approved/Succeeded connection; this runbook never auto-approves private endpoints.'
  } else {
    Add-Finding -Severity 'ok' -Check 'storage.privateEndpointConnections' `
      -Message "$($approvedConnections.Count) Approved/Succeeded."
  }

  return $account
}

# ---------------------------------------------------------------------------
# Front Door Premium and the exact Storage static-website Private Link origin.
# ---------------------------------------------------------------------------

function Test-FrontDoorPrivateOrigin {
  param([Parameter(Mandatory)]$Storage)

  $profile = Invoke-JsonAz @(
    'afd', 'profile', 'show',
    '--resource-group', $ResourceGroup,
    '--profile-name', $FrontDoorProfileName
  )
  if ($profile.sku.name -ne 'Premium_AzureFrontDoor') {
    Add-Finding -Severity 'fail' -Check 'afd.profile.sku' `
      -Message "is '$($profile.sku.name)', expected 'Premium_AzureFrontDoor'. Use migrate-afd-private-link.ps1; this runbook never upgrades SKU."
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.profile.sku' -Message 'Premium_AzureFrontDoor.'
  }
  if ($profile.provisioningState -ne 'Succeeded') {
    Add-Finding -Severity 'fail' -Check 'afd.profile.provisioningState' `
      -Message "is '$($profile.provisioningState)', expected 'Succeeded'."
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.profile.provisioningState' -Message 'Succeeded.'
  }

  $origin = Invoke-JsonAz @(
    'afd', 'origin', 'show',
    '--resource-group', $ResourceGroup,
    '--profile-name', $FrontDoorProfileName,
    '--origin-group-name', $OriginGroupName,
    '--origin-name', $OriginName
  )

  $expectedHost = ([uri]$Storage.primaryEndpoints.web).Host
  if ($origin.enabledState -ne 'Enabled') {
    Add-Finding -Severity 'fail' -Check 'afd.origin.enabledState' `
      -Message "is '$($origin.enabledState)', expected 'Enabled'."
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.origin.enabledState' -Message 'Enabled.'
  }
  if ($origin.provisioningState -ne 'Succeeded') {
    Add-Finding -Severity 'fail' -Check 'afd.origin.provisioningState' `
      -Message "is '$($origin.provisioningState)', expected 'Succeeded'."
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.origin.provisioningState' -Message 'Succeeded.'
  }
  if ($origin.hostName -ne $expectedHost -or $origin.originHostHeader -ne $expectedHost) {
    Add-Finding -Severity 'fail' -Check 'afd.origin.target' `
      -Message "hostName='$($origin.hostName)', originHostHeader='$($origin.originHostHeader)', expected '$expectedHost'."
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.origin.target' -Message $expectedHost
  }
  if ($origin.sharedPrivateLinkResource.groupId -ne 'web') {
    Add-Finding -Severity 'fail' -Check 'afd.origin.privateLink.groupId' `
      -Message "is '$($origin.sharedPrivateLinkResource.groupId)', expected 'web'."
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.origin.privateLink.groupId' -Message 'web.'
  }
  if ($origin.sharedPrivateLinkResource.privateLink.id -ine $Storage.id) {
    Add-Finding -Severity 'fail' -Check 'afd.origin.privateLink.target' `
      -Message "is '$($origin.sharedPrivateLinkResource.privateLink.id)', expected '$($Storage.id)'."
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.origin.privateLink.target' -Message 'expected Storage account.'
  }
  $privateLinkStatus = [string]$origin.sharedPrivateLinkResource.status
  if ([string]::IsNullOrWhiteSpace($privateLinkStatus)) {
    Add-Finding -Severity 'warn' -Check 'afd.origin.privateLink.status' `
      -Message 'not reported by ARM; require the exact web target, an Approved/Succeeded Storage connection, and successful Front Door content probes.'
  } elseif ($privateLinkStatus -ne 'Approved') {
    Add-Finding -Severity 'fail' -Check 'afd.origin.privateLink.status' `
      -Message "is '$privateLinkStatus', expected 'Approved' when reported; this runbook never creates or approves Private Link."
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.origin.privateLink.status' -Message 'Approved.'
  }
}

# ---------------------------------------------------------------------------
# Front Door endpoint state.
# ---------------------------------------------------------------------------

function Test-FrontDoorEndpoint {
  param([bool]$Repair)

  $ep = Invoke-JsonAz @(
    'afd', 'endpoint', 'show',
    '--resource-group', $ResourceGroup,
    '--profile-name', $FrontDoorProfileName,
    '--endpoint-name', $FrontDoorEndpointName
  )
  if ($ep.provisioningState -ne 'Succeeded') {
    Add-Finding -Severity 'fail' -Check 'afd.endpoint.provisioningState' `
      -Message "is '$($ep.provisioningState)', expected 'Succeeded'."
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.endpoint.provisioningState' -Message 'Succeeded.'
  }

  if ($ep.enabledState -ne 'Enabled') {
    Add-Finding -Severity ($Repair ? 'warn' : 'fail') -Check 'afd.endpoint.enabledState' `
      -Message "is '$($ep.enabledState)', expected 'Enabled'."
    if ($Repair) {
      try {
        Invoke-AzMutation @(
          'afd', 'endpoint', 'update',
          '--resource-group', $ResourceGroup,
          '--profile-name', $FrontDoorProfileName,
          '--endpoint-name', $FrontDoorEndpointName,
          '--enabled-state', 'Enabled'
        )
        $ep = Invoke-JsonAz @(
          'afd', 'endpoint', 'show',
          '--resource-group', $ResourceGroup,
          '--profile-name', $FrontDoorProfileName,
          '--endpoint-name', $FrontDoorEndpointName
        )
        if ($ep.enabledState -eq 'Enabled') {
          Add-Finding -Severity 'fixed' -Check 'afd.endpoint' -Message 're-enabled and verified.'
          $script:NeedsAfdPurge = $true
        } else {
          Add-Finding -Severity 'fail' -Check 'afd.endpoint.repair' `
            -Message "update returned success but enabledState is '$($ep.enabledState)'."
        }
      } catch {
        Add-Finding -Severity 'fail' -Check 'afd.endpoint.repair' -Message $_.Exception.Message
      }
    }
  } else {
    Add-Finding -Severity 'ok' -Check 'afd.endpoint.enabledState' -Message "Enabled ($($ep.hostName))."
  }
}

# ---------------------------------------------------------------------------
# Public Front Door HTTP probes. Direct origin probing is forbidden by design.
# ---------------------------------------------------------------------------

function Test-LiveHttp {
  param([Parameter(Mandatory)][string]$BaseUrl)

  $base = $BaseUrl.TrimEnd('/')
  $stamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
  $probes = @(
    @{ Path = '/index.html'; Contains = '<!doctype html>' },
    @{ Path = '/app.js';     Contains = '星空指引新的旅程' }
  )

  foreach ($p in $probes) {
    $url = "$base$($p.Path)?health=$stamp"
    try {
      $resp = Invoke-WebRequest -Uri $url -UseBasicParsing -Method Get -TimeoutSec 30 `
        -SkipHttpErrorCheck
    } catch {
      Add-Finding -Severity 'fail' -Check "http.afd$($p.Path)" `
        -Message "unreachable: $($_.Exception.Message)"
      continue
    }
    if ([int]$resp.StatusCode -ne 200) {
      Add-Finding -Severity 'fail' -Check "http.afd$($p.Path)" `
        -Message "status $($resp.StatusCode)."
      continue
    }
    if ($p.Contains -and -not $resp.Content.Contains($p.Contains)) {
      Add-Finding -Severity 'fail' -Check "http.afd$($p.Path)" `
        -Message "missing marker '$($p.Contains)'."
      continue
    }
    Add-Finding -Severity 'ok' -Check "http.afd$($p.Path)" `
      -Message "200 ($([int]$resp.RawContentLength) bytes)."
  }
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

Write-Host ''
Write-Host '==== runbook-azure-health.ps1 ====' -ForegroundColor Magenta
Write-Host "  subscription   : $SubscriptionId"
Write-Host "  resource group : $ResourceGroup"
Write-Host "  storage account: $StorageAccountName"
Write-Host "  AFD endpoint   : $FrontDoorProfileName / $FrontDoorEndpointName"
Write-Host "  AFD origin     : $OriginGroupName / $OriginName"
Write-Host "  mode           : $(if ($Repair) {'REPAIR (safe/private only)'} else {'CHECK (read-only)'})"
Write-Host ''

try {
  $storage = Test-StoragePrivateBaseline -Repair:$Repair.IsPresent
} catch {
  Add-Finding -Severity 'fail' -Check 'storage.privateBaseline' -Message $_.Exception.Message
  $storage = $null
}

if ($null -ne $storage -and -not [string]::IsNullOrWhiteSpace($storage.primaryEndpoints.web)) {
  try {
    Test-FrontDoorPrivateOrigin -Storage $storage
  } catch {
    Add-Finding -Severity 'fail' -Check 'afd.privateOrigin' -Message $_.Exception.Message
  }
} else {
  Add-Finding -Severity 'fail' -Check 'afd.privateOrigin' `
    -Message 'skipped because the Storage static website endpoint is unavailable.'
}

try {
  Test-FrontDoorEndpoint -Repair:$Repair.IsPresent
} catch {
  Add-Finding -Severity 'fail' -Check 'afd.endpoint' -Message $_.Exception.Message
}

if (-not $SkipHttpProbe) {
  Test-LiveHttp -BaseUrl $FrontDoorUrl
}

if ($Repair -and $script:NeedsAfdPurge -and $PurgeFrontDoorOnRepair -and -not $script:RunbookFailed) {
  Write-Host ''
  Write-Host 'Purging Front Door cache (post-repair)...' -ForegroundColor Cyan
  try {
    Invoke-AzMutation @(
      'afd', 'endpoint', 'purge',
      '--resource-group', $ResourceGroup,
      '--profile-name', $FrontDoorProfileName,
      '--endpoint-name', $FrontDoorEndpointName,
      '--content-paths', '/*'
    )
    Add-Finding -Severity 'fixed' -Check 'afd.purge' -Message 'queued purge of /*.'
  } catch {
    Add-Finding -Severity 'warn' -Check 'afd.purge' -Message $_.Exception.Message
  }
}

$counts = $script:RunbookFindings | Group-Object Severity |
  Select-Object @{N='Severity';E={$_.Name}}, @{N='Count';E={$_.Count}}
Write-Host ''
Write-Host '==== summary ====' -ForegroundColor Magenta
$counts | Format-Table -AutoSize | Out-String | Write-Host

if ($script:RunbookFailed) {
  Write-Host 'Runbook FAILED - at least one private-origin baseline check failed.' -ForegroundColor Red
  exit 1
}
Write-Host 'Runbook OK - private-origin baseline verified.' -ForegroundColor Green
exit 0
