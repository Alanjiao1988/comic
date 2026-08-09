[CmdletBinding()]
param(
  [string]$SubscriptionId = 'efc6ab66-fa38-4648-be7e-d339a1181fc9',
  [string]$ResourceGroup = 'comic',
  [string]$StorageAccountName = 'comicreader199280',
  [string]$FrontDoorProfileName = 'comicreader-afd',
  [string]$FrontDoorEndpointName = 'comicreader199280-cn',
  [string]$OriginGroupName = 'static-web-origin-group',
  [string]$OriginName = 'azure-static-website',
  [string]$PrivateLinkLocation = 'eastasia',
  [string]$RequestMessage = 'comicreader-afd Storage static website web origin',
  [switch]$Apply,
  [switch]$ConfirmPremiumBilling
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

function Invoke-AzJson {
  param([Parameter(Mandatory)][string[]]$Arguments)

  $raw = & az @Arguments --output json
  if ($LASTEXITCODE -ne 0) {
    throw "az command failed: az $($Arguments -join ' ')"
  }
  if ([string]::IsNullOrWhiteSpace($raw)) {
    return $null
  }
  return $raw | ConvertFrom-Json
}

function Assert-Equal {
  param($Actual, $Expected, [string]$Message)
  if ($Actual -ne $Expected) {
    throw "$Message Observed='$Actual', expected='$Expected'."
  }
}

function Get-Profile {
  Invoke-AzJson @(
    'afd', 'profile', 'show',
    '--subscription', $SubscriptionId,
    '--resource-group', $ResourceGroup,
    '--profile-name', $FrontDoorProfileName
  )
}

function Get-Origin {
  $originUrl = "https://management.azure.com/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Cdn/profiles/$FrontDoorProfileName/originGroups/$OriginGroupName/origins/$($OriginName)?api-version=2025-04-15"
  $resource = Invoke-AzJson @('rest', '--method', 'get', '--url', $originUrl)
  return $resource.properties
}

function Get-PrivateEndpointConnections {
  $connections = Invoke-AzJson @(
    'storage', 'account', 'show',
    '--subscription', $SubscriptionId,
    '--resource-group', $ResourceGroup,
    '--name', $StorageAccountName,
    '--query', 'privateEndpointConnections'
  )
  return @($connections)
}

function Wait-ForCondition {
  param(
    [Parameter(Mandatory)][scriptblock]$Probe,
    [Parameter(Mandatory)][scriptblock]$IsReady,
    [Parameter(Mandatory)][string]$Description,
    [int]$TimeoutSeconds = 1200,
    [int]$IntervalSeconds = 15
  )

  $deadline = [DateTimeOffset]::UtcNow.AddSeconds($TimeoutSeconds)
  do {
    $value = & $Probe
    if (& $IsReady $value) {
      return $value
    }
    Start-Sleep -Seconds $IntervalSeconds
  } while ([DateTimeOffset]::UtcNow -lt $deadline)

  throw "Timed out waiting for $Description after $TimeoutSeconds seconds."
}

Write-Host '==== comic Front Door Private Link preflight ====' -ForegroundColor Magenta
Write-Host "subscription : $SubscriptionId"
Write-Host "resource group: $ResourceGroup"
Write-Host "profile       : $FrontDoorProfileName"
Write-Host "storage       : $StorageAccountName"
Write-Host "mode          : $(if ($Apply) { 'APPLY' } else { 'VALIDATE ONLY' })"

$account = Invoke-AzJson @(
  'account', 'show',
  '--subscription', $SubscriptionId
)
Assert-Equal $account.id $SubscriptionId 'Azure subscription mismatch.'

$storage = Invoke-AzJson @(
  'storage', 'account', 'show',
  '--subscription', $SubscriptionId,
  '--resource-group', $ResourceGroup,
  '--name', $StorageAccountName
)
Assert-Equal $storage.provisioningState 'Succeeded' 'Storage account is not ready.'
Assert-Equal $storage.publicNetworkAccess 'Disabled' 'Storage must remain private for this migration.'
Assert-Equal $storage.allowSharedKeyAccess $false 'Shared Key must remain disabled.'
Assert-Equal $storage.allowBlobPublicAccess $false 'Anonymous Blob access must remain disabled.'
if ($storage.tags.SecurityControl -eq 'Ignore') {
  throw 'SecurityControl=Ignore is present. Remove the policy-bypass tag before using the private-link migration.'
}

$profile = Get-Profile
if ($profile.sku.name -notin @('Standard_AzureFrontDoor', 'Premium_AzureFrontDoor')) {
  throw "Unexpected Front Door SKU: $($profile.sku.name)."
}
Assert-Equal $profile.provisioningState 'Succeeded' 'Front Door profile is not ready.'

$securityPolicies = @(Invoke-AzJson @(
  'afd', 'security-policy', 'list',
  '--subscription', $SubscriptionId,
  '--resource-group', $ResourceGroup,
  '--profile-name', $FrontDoorProfileName
))
if ($profile.sku.name -eq 'Standard_AzureFrontDoor' -and $securityPolicies.Count -gt 0) {
  throw 'Standard profile has WAF/security-policy associations. Define Premium WAF mappings before upgrade.'
}

$origins = @(Invoke-AzJson @(
  'afd', 'origin', 'list',
  '--subscription', $SubscriptionId,
  '--resource-group', $ResourceGroup,
  '--profile-name', $FrontDoorProfileName,
  '--origin-group-name', $OriginGroupName
))
if ($origins.Count -ne 1 -or $origins[0].name -ne $OriginName) {
  throw 'The origin group must contain exactly the expected single origin before enabling Private Link.'
}
$origin = $origins[0]
Assert-Equal $origin.enabledState 'Enabled' 'Front Door origin is disabled.'
Assert-Equal $origin.provisioningState 'Succeeded' 'Front Door origin is not ready.'
$staticWebsiteHost = ([uri]$storage.primaryEndpoints.web).Host
Assert-Equal $origin.hostName $staticWebsiteHost 'Origin hostname does not match the Storage static website endpoint.'
Assert-Equal $origin.originHostHeader $origin.hostName 'Origin Host header does not match the static website hostname.'
$storageResourceId = $storage.id
$originAlreadyPrivate =
  $origin.sharedPrivateLinkResource.groupId -eq 'web' -and
  $origin.sharedPrivateLinkResource.privateLink.id -ieq $storageResourceId

$baselineConnectionIds = @(
  Get-PrivateEndpointConnections | ForEach-Object { $_.id }
)

Write-Host '[ok] Storage is private; Shared Key and anonymous Blob access are disabled.' -ForegroundColor Green
Write-Host "[ok] Front Door SKU: $($profile.sku.name); origin: $($origin.hostName)." -ForegroundColor Green
Write-Host "[ok] Existing private endpoint connections: $($baselineConnectionIds.Count)." -ForegroundColor Green

if (-not $Apply) {
  Write-Host ''
  Write-Host 'Validation passed. Applying would:' -ForegroundColor Cyan
  if ($profile.sku.name -eq 'Standard_AzureFrontDoor') {
    Write-Host '  1. Irreversibly upgrade Front Door Standard to Premium (Premium billing starts).'
  } else {
    Write-Host '  1. Keep the existing Premium Front Door tier.'
  }
  if ($originAlreadyPrivate) {
    Write-Host '  2. Retain the existing AFD-managed web Private Link origin.'
    Write-Host '  3. Require an existing Approved/Succeeded Storage connection; no new request is approved.'
  } else {
    Write-Host '  2. Enable AFD-managed Private Link on the existing Storage static website origin (subresource web).'
    Write-Host '  3. Approve only the newly created Storage private endpoint connection.'
  }
  Write-Host '  4. Purge Front Door cache and require HTTP 200 from the stable production URL.'
  Write-Host '  5. Re-verify publicNetworkAccess=Disabled, Shared Key=false, and anonymous Blob=false.'
  Write-Host ''
  Write-Host 'No Azure resources were changed.' -ForegroundColor Yellow
  exit 0
}

if (-not $ConfirmPremiumBilling) {
  throw 'Apply requires -ConfirmPremiumBilling because Standard-to-Premium is billable and cannot be downgraded.'
}

if ($profile.sku.name -eq 'Standard_AzureFrontDoor') {
  Write-Host 'Upgrading Front Door Standard to Premium...' -ForegroundColor Cyan
  $upgradeUrl = "https://management.azure.com/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Cdn/profiles/$FrontDoorProfileName/upgrade?api-version=2025-04-15"
  [void](Invoke-AzJson @(
    'rest', '--method', 'post', '--url', $upgradeUrl,
    '--headers', 'Content-Type=application/json',
    '--body', '{"wafMappingList":[]}'
  ))

  $profile = Wait-ForCondition `
    -Description 'Front Door Premium upgrade' `
    -Probe { Get-Profile } `
    -IsReady { param($value) $value.sku.name -eq 'Premium_AzureFrontDoor' -and $value.provisioningState -eq 'Succeeded' }
  Write-Host '[ok] Front Door Premium upgrade completed.' -ForegroundColor Green
}

if ($originAlreadyPrivate) {
  $readyConnections = @(
    Get-PrivateEndpointConnections |
      Where-Object {
        $_.privateLinkServiceConnectionState.status -eq 'Approved' -and
        $_.provisioningState -eq 'Succeeded'
      }
  )
  if ($readyConnections.Count -lt 1) {
    throw 'The origin is already configured for web Private Link, but Storage has no Approved/Succeeded connection. Review the existing connection manually; this script will not approve an unrelated pre-existing request.'
  }
  Write-Host '[ok] Existing web Private Link and Approved/Succeeded Storage connection retained.' -ForegroundColor Green
} else {
  Write-Host 'Enabling Private Link on the existing Storage static website origin...' -ForegroundColor Cyan
  [void](Invoke-AzJson @(
    'afd', 'origin', 'update',
    '--subscription', $SubscriptionId,
    '--resource-group', $ResourceGroup,
    '--profile-name', $FrontDoorProfileName,
    '--origin-group-name', $OriginGroupName,
    '--origin-name', $OriginName,
    '--host-name', $origin.hostName,
    '--origin-host-header', $origin.originHostHeader,
    '--enable-private-link', 'true',
    '--private-link-resource', $storageResourceId,
    '--private-link-location', $PrivateLinkLocation,
    '--private-link-sub-resource-type', 'web',
    '--private-link-request-message', $RequestMessage
  ))

  $newConnection = Wait-ForCondition `
    -Description 'new Storage private endpoint connection request' `
    -Probe {
      $current = @(Get-PrivateEndpointConnections)
      @($current | Where-Object { $_.id -notin $baselineConnectionIds })
    } `
    -IsReady { param($value) @($value).Count -eq 1 }

  $newConnection = @($newConnection)[0]
  $connectionStatus = $newConnection.privateLinkServiceConnectionState.status
  if ($connectionStatus -eq 'Pending') {
    Write-Host "Approving new private endpoint connection: $($newConnection.name)" -ForegroundColor Cyan
    [void](Invoke-AzJson @(
      'storage', 'account', 'private-endpoint-connection', 'approve',
      '--subscription', $SubscriptionId,
      '--id', $newConnection.id,
      '--description', 'Approved for Azure Front Door Premium private access to Storage static website web subresource.'
    ))
  } elseif ($connectionStatus -ne 'Approved') {
    throw "New private endpoint connection is in unexpected state '$connectionStatus'."
  }

  [void](Wait-ForCondition `
    -Description 'Storage private endpoint Approved/Succeeded state' `
    -Probe {
      @(Get-PrivateEndpointConnections | Where-Object { $_.id -eq $newConnection.id })[0]
    } `
    -IsReady {
      param($value)
      $null -ne $value -and
        $value.privateLinkServiceConnectionState.status -eq 'Approved' -and
        $value.provisioningState -eq 'Succeeded'
    })
}

$originState = Get-Origin
$reportedStatus = [string]$originState.sharedPrivateLinkResource.status
if (-not [string]::IsNullOrWhiteSpace($reportedStatus) -and $reportedStatus -ne 'Approved') {
  throw "AFD reports Private Link status '$reportedStatus', expected Approved when reported."
}
if ([string]::IsNullOrWhiteSpace($reportedStatus)) {
  Write-Warning 'AFD Private Link status is not reported by ARM; the Storage connection and end-to-end HTTP content checks are the authoritative postconditions.'
} else {
  Write-Host '[ok] AFD origin Private Link status is Approved.' -ForegroundColor Green
}

Write-Host 'Purging cached outage responses...' -ForegroundColor Cyan
& az afd endpoint purge `
  --subscription $SubscriptionId `
  --resource-group $ResourceGroup `
  --profile-name $FrontDoorProfileName `
  --endpoint-name $FrontDoorEndpointName `
  --content-paths '/*' `
  --no-wait `
  --output none
if ($LASTEXITCODE -ne 0) {
  throw 'Front Door purge request failed.'
}

$endpoint = Invoke-AzJson @(
  'afd', 'endpoint', 'show',
  '--subscription', $SubscriptionId,
  '--resource-group', $ResourceGroup,
  '--profile-name', $FrontDoorProfileName,
  '--endpoint-name', $FrontDoorEndpointName
)
$frontDoorUrl = "https://$($endpoint.hostName)"

$liveResult = Wait-ForCondition `
  -Description 'Front Door website HTTP 200' `
  -TimeoutSeconds 900 `
  -Probe {
    try {
      $response = Invoke-WebRequest -Uri "$frontDoorUrl/?health=$([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())" `
        -UseBasicParsing -TimeoutSec 30 -SkipHttpErrorCheck
      [pscustomobject]@{ StatusCode = [int]$response.StatusCode; Content = $response.Content }
    } catch {
      [pscustomobject]@{ StatusCode = 0; Content = $_.Exception.Message }
    }
  } `
  -IsReady { param($value) $value.StatusCode -eq 200 -and $value.Content.Contains('<!doctype html>') }
Write-Host "[ok] Front Door website returned $($liveResult.StatusCode)." -ForegroundColor Green

$appResponse = Invoke-WebRequest -Uri "$frontDoorUrl/app.js?health=$([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())" `
  -UseBasicParsing -TimeoutSec 30 -SkipHttpErrorCheck
Assert-Equal ([int]$appResponse.StatusCode) 200 'Front Door app.js check failed.'
if (-not $appResponse.Content.Contains('星空指引新的旅程')) {
  throw 'Front Door app.js is missing the expected current-content marker.'
}

$storage = Invoke-AzJson @(
  'storage', 'account', 'show',
  '--subscription', $SubscriptionId,
  '--resource-group', $ResourceGroup,
  '--name', $StorageAccountName
)
Assert-Equal $storage.publicNetworkAccess 'Disabled' 'Storage public network access changed unexpectedly.'
Assert-Equal $storage.allowSharedKeyAccess $false 'Shared Key changed unexpectedly.'
Assert-Equal $storage.allowBlobPublicAccess $false 'Anonymous Blob access changed unexpectedly.'

Write-Host ''
Write-Host 'Private-link migration and production validation completed successfully.' -ForegroundColor Green
