<#
.SYNOPSIS
  Azure Automation runbook: enforces the comic-reader private-origin baseline.

.DESCRIPTION
  Runs hourly inside an Azure Automation account using its system-assigned
  managed identity. The supported production architecture is:

    - Storage public network access disabled.
    - Storage Shared Key and anonymous Blob access disabled.
    - Azure Front Door Premium serving the public site.
    - The configured static-website origin using an Approved Private Link to
      the Storage account's `web` subresource.
    - At least one Storage private endpoint connection in Approved state.

  The runbook may only make security-tightening or reversible availability
  repairs: it can disable Storage public access/authentication mechanisms and
  re-enable the existing Front Door endpoint. It never enables Storage public
  access, upgrades the Front Door SKU, creates Private Link resources, or
  approves private endpoint connections. Architecture drift fails the job and
  must be recovered with scripts/migrate-afd-private-link.ps1 under explicit
  operator control.

  Required modules in the Automation Account (PowerShell 7.2 runtime):
    - Az.Accounts  (managed identity sign-in + ARM reads)
    - Az.Storage   (Storage security hardening)
    - Az.Cdn       (Front Door endpoint management)

  Required role assignments for the Automation Account's managed identity:
    - "Storage Account Contributor" on the storage account
    - "CDN Profile Contributor" on the AFD profile

.NOTES
  Author : comic-reader project
  Repo   : Alanjiao1988/comic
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
  [switch]$PurgeFrontDoorOnRepair
)

$ErrorActionPreference = 'Stop'
$startedAt = Get-Date
Write-Output "[$($startedAt.ToString('o'))] comic-reader private-origin health check starting"

# --- sign in as the Automation Account's managed identity ----------------
$null = Disable-AzContextAutosave -Scope Process
try {
  $azProfile = Connect-AzAccount -Identity -SubscriptionId $SubscriptionId -ErrorAction Stop
} catch {
  throw "Connect-AzAccount -Identity failed: $($_.Exception.Message). The Automation Account needs a system-assigned managed identity."
}
$ctx = Set-AzContext -SubscriptionId $SubscriptionId
Write-Output "signed in as $($ctx.Account.Id) on subscription $($ctx.Subscription.Name)"

$repairs  = New-Object System.Collections.Generic.List[string]
$findings = New-Object System.Collections.Generic.List[string]
$errors   = New-Object System.Collections.Generic.List[string]
$endpointWasReenabled = $false
$httpHealthy = $false

function Add-Ok     ([string]$msg) { $findings.Add($msg); Write-Output "[ok]    $msg" }
function Add-Fix    ([string]$msg) { $repairs.Add($msg);  Write-Output "[fix]   $msg" }
function Add-Error  ([string]$msg) { $errors.Add($msg);   Write-Warning "[error] $msg" }

function Get-ArmJson {
  param([Parameter(Mandatory)][string]$Path)

  $response = Invoke-AzRestMethod -Method GET -Path $Path
  if ([string]::IsNullOrWhiteSpace($response.Content)) {
    throw "ARM GET returned an empty response for $Path"
  }
  return $response.Content | ConvertFrom-Json
}

$storageResourceId = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Storage/storageAccounts/$StorageAccountName"
$profileResourceId = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Cdn/profiles/$FrontDoorProfileName"
$originResourceId = "$profileResourceId/originGroups/$OriginGroupName/origins/$OriginName"
$storage = $null

# --- 1. Storage private/security baseline ---------------------------------
try {
  $storage = Get-ArmJson -Path "${storageResourceId}?api-version=2023-05-01"
  $storageDrift = New-Object System.Collections.Generic.List[string]

  if ($storage.properties.publicNetworkAccess -ne 'Disabled') {
    $storageDrift.Add("publicNetworkAccess='$($storage.properties.publicNetworkAccess)'")
  }
  if ($storage.properties.allowSharedKeyAccess -ne $false) {
    $storageDrift.Add("allowSharedKeyAccess='$($storage.properties.allowSharedKeyAccess)'")
  }
  if ($storage.properties.allowBlobPublicAccess -ne $false) {
    $storageDrift.Add("allowBlobPublicAccess='$($storage.properties.allowBlobPublicAccess)'")
  }

  if ($storageDrift.Count -gt 0) {
    $before = $storageDrift -join ', '
    Set-AzStorageAccount -ResourceGroupName $ResourceGroup -Name $StorageAccountName `
      -PublicNetworkAccess Disabled `
      -AllowSharedKeyAccess $false `
      -AllowBlobPublicAccess $false | Out-Null

    # A successful ARM request is not proof of persisted state. Re-read all
    # security postconditions before reporting a repair.
    $storage = Get-ArmJson -Path "${storageResourceId}?api-version=2023-05-01"
    $remainingDrift = New-Object System.Collections.Generic.List[string]
    if ($storage.properties.publicNetworkAccess -ne 'Disabled') {
      $remainingDrift.Add("publicNetworkAccess='$($storage.properties.publicNetworkAccess)'")
    }
    if ($storage.properties.allowSharedKeyAccess -ne $false) {
      $remainingDrift.Add("allowSharedKeyAccess='$($storage.properties.allowSharedKeyAccess)'")
    }
    if ($storage.properties.allowBlobPublicAccess -ne $false) {
      $remainingDrift.Add("allowBlobPublicAccess='$($storage.properties.allowBlobPublicAccess)'")
    }

    if ($remainingDrift.Count -gt 0) {
      Add-Error "storage security hardening did not persist: $($remainingDrift -join ', '). Requested only private settings; public access was never enabled."
    } else {
      Add-Fix "storage security hardened and verified ($before -> publicNetworkAccess=Disabled, allowSharedKeyAccess=false, allowBlobPublicAccess=false)"
    }
  } else {
    Add-Ok 'storage security = publicNetworkAccess Disabled; Shared Key false; anonymous Blob false'
  }

  if ([string]::IsNullOrWhiteSpace($storage.properties.primaryEndpoints.web)) {
    Add-Error 'storage.staticEndpoint is empty; the static website must be enabled without opening public network access.'
  } else {
    Add-Ok "storage.staticEndpoint = $($storage.properties.primaryEndpoints.web)"
  }

  $approvedConnections = @(
    $storage.properties.privateEndpointConnections |
      Where-Object {
        $_.properties.privateLinkServiceConnectionState.status -eq 'Approved' -and
        $_.properties.provisioningState -eq 'Succeeded'
      }
  )
  if ($approvedConnections.Count -lt 1) {
    Add-Error 'storage.privateEndpointConnections has no Approved/Succeeded connection. The runbook will not auto-approve a connection.'
  } else {
    Add-Ok "storage.privateEndpointConnections = $($approvedConnections.Count) Approved/Succeeded"
  }
} catch {
  Add-Error "storage private baseline check failed: $($_.Exception.Message)"
}

# --- 2. AFD Premium + target origin Private Link --------------------------
try {
  $profile = Get-ArmJson -Path "${profileResourceId}?api-version=2025-04-15"
  if ($profile.sku.name -ne 'Premium_AzureFrontDoor') {
    Add-Error "afd.profile.sku = '$($profile.sku.name)', expected 'Premium_AzureFrontDoor'. Run scripts/migrate-afd-private-link.ps1 with explicit billing confirmation; this runbook never upgrades SKU."
  } else {
    Add-Ok 'afd.profile.sku = Premium_AzureFrontDoor'
  }
  if ($profile.properties.provisioningState -ne 'Succeeded') {
    Add-Error "afd.profile.provisioningState = '$($profile.properties.provisioningState)', expected 'Succeeded'."
  } else {
    Add-Ok 'afd.profile.provisioningState = Succeeded'
  }
} catch {
  Add-Error "AFD profile check failed: $($_.Exception.Message)"
}

try {
  if ($null -eq $storage) {
    throw 'Storage state is unavailable, so the origin target cannot be verified.'
  }

  $origin = Get-ArmJson -Path "${originResourceId}?api-version=2025-04-15"
  $expectedHost = ([uri]$storage.properties.primaryEndpoints.web).Host
  $privateLink = $origin.properties.sharedPrivateLinkResource

  if ($origin.properties.enabledState -ne 'Enabled') {
    Add-Error "afd.origin.enabledState = '$($origin.properties.enabledState)', expected 'Enabled'."
  } else {
    Add-Ok 'afd.origin.enabledState = Enabled'
  }
  if ($origin.properties.provisioningState -ne 'Succeeded') {
    Add-Error "afd.origin.provisioningState = '$($origin.properties.provisioningState)', expected 'Succeeded'."
  } else {
    Add-Ok 'afd.origin.provisioningState = Succeeded'
  }
  if ($origin.properties.hostName -ne $expectedHost -or $origin.properties.originHostHeader -ne $expectedHost) {
    Add-Error "afd.origin target mismatch: hostName='$($origin.properties.hostName)', originHostHeader='$($origin.properties.originHostHeader)', expected '$expectedHost'."
  } else {
    Add-Ok "afd.origin target = $expectedHost"
  }
  if ($privateLink.groupId -ne 'web') {
    Add-Error "afd.origin.privateLink.groupId = '$($privateLink.groupId)', expected 'web'."
  } else {
    Add-Ok 'afd.origin.privateLink.groupId = web'
  }
  if ($privateLink.privateLink.id -ine $storage.id) {
    Add-Error "afd.origin.privateLink target = '$($privateLink.privateLink.id)', expected '$($storage.id)'."
  } else {
    Add-Ok 'afd.origin.privateLink target = expected Storage account'
  }
  $privateLinkStatus = [string]$privateLink.status
  if ([string]::IsNullOrWhiteSpace($privateLinkStatus)) {
    Add-Ok 'afd.origin.privateLink.status is not reported by ARM; exact web target, Storage Approved/Succeeded PEC, and Front Door content probes are required instead'
  } elseif ($privateLinkStatus -ne 'Approved') {
    Add-Error "afd.origin.privateLink.status = '$privateLinkStatus', expected 'Approved' when reported. The runbook will not create or approve Private Link."
  } else {
    Add-Ok 'afd.origin.privateLink.status = Approved'
  }
} catch {
  Add-Error "AFD origin Private Link check failed: $($_.Exception.Message)"
}

# --- 3. AFD endpoint state -------------------------------------------------
try {
  $ep = Get-AzFrontDoorCdnEndpoint -ResourceGroupName $ResourceGroup `
    -ProfileName $FrontDoorProfileName -EndpointName $FrontDoorEndpointName

  if ($ep.ProvisioningState -ne 'Succeeded') {
    Add-Error "afd.endpoint.provisioningState = '$($ep.ProvisioningState)', expected 'Succeeded'."
  } else {
    Add-Ok 'afd.endpoint.provisioningState = Succeeded'
  }

  if ($ep.EnabledState -ne 'Enabled') {
    $prev = $ep.EnabledState
    Update-AzFrontDoorCdnEndpoint -ResourceGroupName $ResourceGroup `
      -ProfileName $FrontDoorProfileName -EndpointName $FrontDoorEndpointName `
      -EnabledState Enabled | Out-Null
    $ep = Get-AzFrontDoorCdnEndpoint -ResourceGroupName $ResourceGroup `
      -ProfileName $FrontDoorProfileName -EndpointName $FrontDoorEndpointName
    if ($ep.EnabledState -eq 'Enabled') {
      Add-Fix "afd.endpoint: $prev -> Enabled (verified)"
      $endpointWasReenabled = $true
    } else {
      Add-Error "afd.endpoint repair did not persist: observed '$($ep.EnabledState)'."
    }
  } else {
    Add-Ok "afd.endpoint = Enabled ($($ep.HostName))"
  }
} catch {
  Add-Error "AFD endpoint check failed: $($_.Exception.Message)"
}

# --- 4. End-to-end Front Door data-plane probes ---------------------------
try {
  $baseUrl = $FrontDoorUrl.TrimEnd('/')
  $stamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
  $httpProbes = @(
    @{ Path = '/index.html'; Contains = '<!doctype html>' },
    @{ Path = '/app.js'; Contains = '星空指引新的旅程' }
  )
  $probeFailures = New-Object System.Collections.Generic.List[string]
  foreach ($probe in $httpProbes) {
    $url = "$baseUrl$($probe.Path)?health=$stamp"
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing -Method Get `
      -TimeoutSec 30 -SkipHttpErrorCheck
    if ([int]$response.StatusCode -ne 200) {
      $probeFailures.Add("$($probe.Path) returned $([int]$response.StatusCode)")
      continue
    }
    if (-not $response.Content.Contains($probe.Contains)) {
      $probeFailures.Add("$($probe.Path) is missing marker '$($probe.Contains)'")
      continue
    }
    Add-Ok "afd.http$($probe.Path) = 200 with expected content"
  }
  if ($probeFailures.Count -gt 0) {
    Add-Error "Front Door content probes failed: $($probeFailures -join '; ')"
  } else {
    $httpHealthy = $true
  }
} catch {
  Add-Error "Front Door content probe failed: $($_.Exception.Message)"
}

# --- summary ---------------------------------------------------------------
Write-Output ''
Write-Output '==== summary ===='
Write-Output "ok      : $($findings.Count)"
Write-Output "repaired: $($repairs.Count)"
Write-Output "errors  : $($errors.Count)"

if ($endpointWasReenabled -and $PurgeFrontDoorOnRepair -and $errors.Count -eq 0 -and $httpHealthy) {
  try {
    Clear-AzFrontDoorCdnEndpointContent -ResourceGroupName $ResourceGroup `
      -ProfileName $FrontDoorProfileName -EndpointName $FrontDoorEndpointName `
      -ContentPath '/*' | Out-Null
    Write-Output 'purged AFD cache (/*)'
  } catch {
    Write-Warning "AFD purge failed (non-fatal): $($_.Exception.Message)"
  }
}

$elapsed = (Get-Date) - $startedAt
Write-Output "[$((Get-Date).ToString('o'))] done in $([int]$elapsed.TotalSeconds)s"

if ($errors.Count -gt 0) {
  throw "comic-reader private-origin health runbook saw $($errors.Count) error(s); see warnings above."
}
