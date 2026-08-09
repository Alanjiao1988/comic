[CmdletBinding()]
param(
  [Parameter(Mandatory)][string]$RunbookPath
)

$ErrorActionPreference = 'Stop'
$global:MockAzureState = $env:COMIC_RUNBOOK_MOCK_SCENARIO | ConvertFrom-Json

function global:az {
  $arguments = @($args | ForEach-Object { $_.ToString() })
  $command = ($arguments | Select-Object -First 4) -join ' '
  $state = $global:MockAzureState
  $global:LASTEXITCODE = 0

  if ($command -eq 'storage account show --name') {
    $connections = @()
    if ($state.storagePeStatus) {
      $connections = @(
        [pscustomobject]@{
          privateLinkServiceConnectionState = [pscustomobject]@{
            status = $state.storagePeStatus
          }
          provisioningState = $state.storagePeProvisioningState
        }
      )
    }
    [pscustomobject]@{
      id                    = $state.storageId
      publicNetworkAccess   = $state.publicNetworkAccess
      allowSharedKeyAccess  = $state.allowSharedKeyAccess
      allowBlobPublicAccess = $state.allowBlobPublicAccess
      primaryEndpoints      = [pscustomobject]@{ web = $state.webEndpoint }
      privateEndpointConnections = $connections
    } | ConvertTo-Json -Depth 20 -Compress
    return
  }

  if ($command -eq 'storage account update --name') {
    Write-Host "[mock-mutation] $($arguments -join ' ')"
    if ($state.persistStorageHardening) {
      $state.publicNetworkAccess = $arguments[$arguments.IndexOf('--public-network-access') + 1]
      $state.allowSharedKeyAccess = [bool]::Parse($arguments[$arguments.IndexOf('--allow-shared-key-access') + 1])
      $state.allowBlobPublicAccess = [bool]::Parse($arguments[$arguments.IndexOf('--allow-blob-public-access') + 1])
    }
    return
  }

  if ($command -eq 'afd profile show --resource-group') {
    [pscustomobject]@{
      sku               = [pscustomobject]@{ name = $state.profileSku }
      provisioningState = $state.profileProvisioningState
    } | ConvertTo-Json -Depth 10 -Compress
    return
  }

  if ($command -eq 'afd origin show --resource-group') {
    [pscustomobject]@{
      enabledState      = $state.originEnabledState
      provisioningState = $state.originProvisioningState
      hostName           = $state.originHost
      originHostHeader   = $state.originHostHeader
      sharedPrivateLinkResource = [pscustomobject]@{
        groupId     = $state.originGroupId
        privateLink = [pscustomobject]@{ id = $state.originPrivateLinkId }
        status      = $state.originPrivateLinkStatus
      }
    } | ConvertTo-Json -Depth 10 -Compress
    return
  }

  if ($command -eq 'afd endpoint show --resource-group') {
    [pscustomobject]@{
      enabledState      = $state.endpointEnabledState
      provisioningState = $state.endpointProvisioningState
      hostName           = 'mock.example.test'
    } | ConvertTo-Json -Depth 10 -Compress
    return
  }

  if ($command -eq 'afd endpoint update --resource-group') {
    Write-Host "[mock-mutation] $($arguments -join ' ')"
    if ($state.persistEndpointRepair) {
      $state.endpointEnabledState = $arguments[$arguments.IndexOf('--enabled-state') + 1]
    }
    return
  }

  if ($command -eq 'afd endpoint purge --resource-group') {
    Write-Host "[mock-mutation] $($arguments -join ' ')"
    return
  }

  $global:LASTEXITCODE = 2
  Write-Error "Unexpected az command: $($arguments -join ' ')"
}

& $RunbookPath `
  -SubscriptionId '00000000-0000-0000-0000-000000000000' `
  -Repair:$global:MockAzureState.repair `
  -SkipHttpProbe
$runbookExitCode = $LASTEXITCODE
exit $runbookExitCode
