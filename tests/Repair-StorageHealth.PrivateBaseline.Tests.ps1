[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$runbookPath = (Resolve-Path -LiteralPath (
  Join-Path $PSScriptRoot '..\scripts\automation\Repair-StorageHealth.ps1'
)).Path
$storageId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/comic/providers/Microsoft.Storage/storageAccounts/comicreader199280'
$webEndpoint = 'https://comicreader199280.z7.web.core.windows.net/'
$webHost = ([uri]$webEndpoint).Host

function Assert-True {
  param([bool]$Condition, [string]$Message)
  if (-not $Condition) { throw $Message }
}

function Assert-Equal {
  param($Actual, $Expected, [string]$Message)
  if ($Actual -ne $Expected) {
    throw "$Message`nExpected: $Expected`nActual: $Actual"
  }
}

function Assert-Contains {
  param([string]$Text, [string]$Expected, [string]$Message)
  Assert-True -Condition $Text.Contains($Expected) -Message "$Message`nExpected: $Expected`nActual:`n$Text"
}

function Assert-NotContains {
  param([string]$Text, [string]$Unexpected, [string]$Message)
  Assert-True -Condition (-not $Text.Contains($Unexpected)) -Message "$Message`nUnexpected: $Unexpected`nActual:`n$Text"
}

function Disable-AzContextAutosave {
  [CmdletBinding()]
  param([string]$Scope)
}

function Connect-AzAccount {
  [CmdletBinding()]
  param([switch]$Identity, [string]$SubscriptionId)
  [pscustomobject]@{ Account = 'mock' }
}

function Set-AzContext {
  [CmdletBinding()]
  param([string]$SubscriptionId)
  [pscustomobject]@{
    Account      = [pscustomobject]@{ Id = 'mock-managed-identity' }
    Subscription = [pscustomobject]@{ Name = 'mock-subscription' }
  }
}

function Invoke-AzRestMethod {
  [CmdletBinding()]
  param([string]$Method, [string]$Path)

  $global:RunbookTestScenario.RestCalls.Add($Path)
  $state = $global:RunbookTestScenario

  if ($Path -match '/providers/Microsoft\.Storage/storageAccounts/[^/?]+\?') {
    $connections = @()
    if ($state.StoragePeStatus) {
      $connections = @(
        [pscustomobject]@{
          id = "$storageId/privateEndpointConnections/mock"
          properties = [pscustomobject]@{
            privateLinkServiceConnectionState = [pscustomobject]@{
              status = $state.StoragePeStatus
            }
            provisioningState = $state.StoragePeProvisioningState
          }
        }
      )
    }
    $body = [pscustomobject]@{
      id = $storageId
      properties = [pscustomobject]@{
        publicNetworkAccess       = $state.PublicNetworkAccess
        allowSharedKeyAccess      = $state.AllowSharedKeyAccess
        allowBlobPublicAccess     = $state.AllowBlobPublicAccess
        primaryEndpoints          = [pscustomobject]@{ web = $state.WebEndpoint }
        privateEndpointConnections = $connections
      }
    }
  } elseif ($Path -match '/originGroups/[^/]+/origins/[^/?]+\?') {
    $body = [pscustomobject]@{
      properties = [pscustomobject]@{
        enabledState      = $state.OriginEnabledState
        provisioningState = $state.OriginProvisioningState
        hostName           = $state.OriginHost
        originHostHeader   = $state.OriginHostHeader
        sharedPrivateLinkResource = [pscustomobject]@{
          groupId     = $state.OriginGroupId
          privateLink = [pscustomobject]@{ id = $state.OriginPrivateLinkId }
          status      = $state.OriginPrivateLinkStatus
        }
      }
    }
  } elseif ($Path -match '/providers/Microsoft\.Cdn/profiles/[^/?]+\?') {
    $body = [pscustomobject]@{
      sku        = [pscustomobject]@{ name = $state.ProfileSku }
      properties = [pscustomobject]@{ provisioningState = $state.ProfileProvisioningState }
    }
  } else {
    throw "Unexpected ARM path: $Path"
  }

  [pscustomobject]@{ Content = ($body | ConvertTo-Json -Depth 20 -Compress) }
}

function Set-AzStorageAccount {
  [CmdletBinding()]
  param(
    [string]$ResourceGroupName,
    [string]$Name,
    [string]$PublicNetworkAccess,
    [bool]$AllowSharedKeyAccess,
    [bool]$AllowBlobPublicAccess
  )

  $state = $global:RunbookTestScenario
  $state.SetCalls.Add([pscustomobject]@{
    PublicNetworkAccess   = $PublicNetworkAccess
    AllowSharedKeyAccess  = $AllowSharedKeyAccess
    AllowBlobPublicAccess = $AllowBlobPublicAccess
  })
  if ($state.PersistStorageHardening) {
    $state.PublicNetworkAccess = $PublicNetworkAccess
    $state.AllowSharedKeyAccess = $AllowSharedKeyAccess
    $state.AllowBlobPublicAccess = $AllowBlobPublicAccess
  }
}

function Get-AzFrontDoorCdnEndpoint {
  [CmdletBinding()]
  param([string]$ResourceGroupName, [string]$ProfileName, [string]$EndpointName)
  [pscustomobject]@{
    EnabledState      = $global:RunbookTestScenario.EndpointEnabledState
    ProvisioningState = $global:RunbookTestScenario.EndpointProvisioningState
    HostName           = 'mock.example.test'
  }
}

function Invoke-WebRequest {
  [CmdletBinding()]
  param(
    [string]$Uri,
    [switch]$UseBasicParsing,
    [string]$Method,
    [int]$TimeoutSec,
    [switch]$SkipHttpErrorCheck
  )
  $state = $global:RunbookTestScenario
  $content = if ($Uri -match '/index\.html') {
    if ($state.IndexMarkerPresent) { '<!doctype html><title>mock</title>' } else { '<html>wrong</html>' }
  } else {
    if ($state.AppMarkerPresent) { '星空指引新的旅程' } else { 'wrong app' }
  }
  [pscustomobject]@{
    StatusCode = $state.HttpStatusCode
    Content = $content
  }
}

function Update-AzFrontDoorCdnEndpoint {
  [CmdletBinding()]
  param(
    [string]$ResourceGroupName,
    [string]$ProfileName,
    [string]$EndpointName,
    [string]$EnabledState
  )
  $global:RunbookTestScenario.EndpointUpdateCalls++
  if ($global:RunbookTestScenario.PersistEndpointRepair) {
    $global:RunbookTestScenario.EndpointEnabledState = $EnabledState
  }
}

function Clear-AzFrontDoorCdnEndpointContent {
  [CmdletBinding()]
  param(
    [string]$ResourceGroupName,
    [string]$ProfileName,
    [string]$EndpointName,
    [string]$ContentPath
  )
  $global:RunbookTestScenario.PurgeCalls++
}

function Invoke-Scenario {
  param([hashtable]$Overrides = @{})

  $defaults = @{
    PublicNetworkAccess        = 'Disabled'
    AllowSharedKeyAccess       = $false
    AllowBlobPublicAccess      = $false
    PersistStorageHardening    = $true
    WebEndpoint                = $webEndpoint
    StoragePeStatus            = 'Approved'
    StoragePeProvisioningState = 'Succeeded'
    ProfileSku                 = 'Premium_AzureFrontDoor'
    ProfileProvisioningState   = 'Succeeded'
    OriginEnabledState         = 'Enabled'
    OriginProvisioningState    = 'Succeeded'
    OriginHost                 = $webHost
    OriginHostHeader           = $webHost
    OriginGroupId              = 'web'
    OriginPrivateLinkId        = $storageId
    OriginPrivateLinkStatus    = 'Approved'
    EndpointEnabledState       = 'Enabled'
    EndpointProvisioningState  = 'Succeeded'
    PersistEndpointRepair      = $true
    HttpStatusCode             = 200
    IndexMarkerPresent         = $true
    AppMarkerPresent           = $true
    PurgeOnRepair              = $false
  }
  foreach ($key in $Overrides.Keys) { $defaults[$key] = $Overrides[$key] }

  $global:RunbookTestScenario = [pscustomobject]@{
    PublicNetworkAccess        = $defaults.PublicNetworkAccess
    AllowSharedKeyAccess       = $defaults.AllowSharedKeyAccess
    AllowBlobPublicAccess      = $defaults.AllowBlobPublicAccess
    PersistStorageHardening    = $defaults.PersistStorageHardening
    WebEndpoint                = $defaults.WebEndpoint
    StoragePeStatus            = $defaults.StoragePeStatus
    StoragePeProvisioningState = $defaults.StoragePeProvisioningState
    ProfileSku                 = $defaults.ProfileSku
    ProfileProvisioningState   = $defaults.ProfileProvisioningState
    OriginEnabledState         = $defaults.OriginEnabledState
    OriginProvisioningState    = $defaults.OriginProvisioningState
    OriginHost                 = $defaults.OriginHost
    OriginHostHeader           = $defaults.OriginHostHeader
    OriginGroupId              = $defaults.OriginGroupId
    OriginPrivateLinkId        = $defaults.OriginPrivateLinkId
    OriginPrivateLinkStatus    = $defaults.OriginPrivateLinkStatus
    EndpointEnabledState       = $defaults.EndpointEnabledState
    EndpointProvisioningState  = $defaults.EndpointProvisioningState
    PersistEndpointRepair      = $defaults.PersistEndpointRepair
    HttpStatusCode             = $defaults.HttpStatusCode
    IndexMarkerPresent         = $defaults.IndexMarkerPresent
    AppMarkerPresent           = $defaults.AppMarkerPresent
    RestCalls                  = [System.Collections.Generic.List[string]]::new()
    SetCalls                   = [System.Collections.Generic.List[object]]::new()
    EndpointUpdateCalls        = 0
    PurgeCalls                 = 0
  }

  $records = [System.Collections.Generic.List[string]]::new()
  $threw = $false
  try {
    & $runbookPath `
      -SubscriptionId '00000000-0000-0000-0000-000000000000' `
      -PurgeFrontDoorOnRepair:$defaults.PurgeOnRepair *>&1 |
      ForEach-Object { $records.Add($_.ToString()) }
  } catch {
    $threw = $true
    $records.Add($_.Exception.Message)
  }

  [pscustomobject]@{
    Threw              = $threw
    Text               = $records -join "`n"
    RestCalls          = @($global:RunbookTestScenario.RestCalls)
    SetCalls           = @($global:RunbookTestScenario.SetCalls)
    EndpointUpdateCalls = $global:RunbookTestScenario.EndpointUpdateCalls
    PurgeCalls         = $global:RunbookTestScenario.PurgeCalls
  }
}

$healthy = Invoke-Scenario
Assert-True (-not $healthy.Threw) 'The complete private baseline must pass.'
Assert-Equal $healthy.SetCalls.Count 0 'A healthy private baseline must not mutate Storage.'
Assert-Contains $healthy.Text 'afd.profile.sku = Premium_AzureFrontDoor' 'Premium must be checked.'
Assert-Contains $healthy.Text 'afd.origin.privateLink.groupId = web' 'The web subresource must be checked.'
Assert-Contains $healthy.Text 'afd.origin.privateLink.status = Approved' 'AFD Private Link approval must be checked.'
Assert-Contains $healthy.Text 'storage.privateEndpointConnections = 1 Approved/Succeeded' 'Storage PE readiness must be checked.'
Assert-Contains $healthy.Text 'afd.http/index.html = 200 with expected content' 'The live Front Door index must be checked.'
Assert-Contains $healthy.Text 'afd.http/app.js = 200 with expected content' 'The live Front Door app marker must be checked.'

$hardened = Invoke-Scenario -Overrides @{
  PublicNetworkAccess     = 'Enabled'
  AllowSharedKeyAccess    = $true
  AllowBlobPublicAccess   = $true
}
Assert-True (-not $hardened.Threw) 'Persisted security hardening must leave the job successful.'
Assert-Equal $hardened.SetCalls.Count 1 'Storage hardening must use one atomic update.'
Assert-Equal $hardened.SetCalls[0].PublicNetworkAccess 'Disabled' 'The runbook must only disable public network access.'
Assert-Equal $hardened.SetCalls[0].AllowSharedKeyAccess $false 'The runbook must disable Shared Key.'
Assert-Equal $hardened.SetCalls[0].AllowBlobPublicAccess $false 'The runbook must disable anonymous Blob access.'
Assert-Contains $hardened.Text '[fix]   storage security hardened and verified' 'Hardening must be reported only after verification.'

$rewrite = Invoke-Scenario -Overrides @{
  PublicNetworkAccess     = 'Enabled'
  AllowSharedKeyAccess    = $true
  AllowBlobPublicAccess   = $true
  PersistStorageHardening = $false
}
Assert-True $rewrite.Threw 'A hardening request that does not persist must fail the job.'
Assert-Contains $rewrite.Text 'storage security hardening did not persist' 'Postcondition drift must be precise.'
Assert-NotContains $rewrite.Text '[fix]   storage security hardened' 'Unpersisted changes must never be reported as fixed.'

$standardSku = Invoke-Scenario -Overrides @{ ProfileSku = 'Standard_AzureFrontDoor' }
Assert-True $standardSku.Threw 'Standard Front Door must fail the private baseline.'
Assert-Contains $standardSku.Text "expected 'Premium_AzureFrontDoor'" 'SKU failure must state the exact expected tier.'
Assert-Equal $standardSku.SetCalls.Count 0 'SKU drift must not trigger unrelated Storage mutation.'

$pendingOrigin = Invoke-Scenario -Overrides @{ OriginPrivateLinkStatus = 'Pending' }
Assert-True $pendingOrigin.Threw 'Pending AFD Private Link must fail.'
Assert-Contains $pendingOrigin.Text "afd.origin.privateLink.status = 'Pending', expected 'Approved'" `
  'Pending AFD Private Link must be reported.'

$unreportedOrigin = Invoke-Scenario -Overrides @{ OriginPrivateLinkStatus = $null }
Assert-True (-not $unreportedOrigin.Threw) `
  'Null AFD status must pass when exact origin, Approved/Succeeded Storage PEC, and HTTP content probes pass.'
Assert-Contains $unreportedOrigin.Text 'status is not reported by ARM' `
  'An indeterminate ARM status must remain visible.'

$wrongGroup = Invoke-Scenario -Overrides @{ OriginGroupId = 'blob' }
Assert-True $wrongGroup.Threw 'A Blob Private Link must not satisfy the static website baseline.'
Assert-Contains $wrongGroup.Text "afd.origin.privateLink.groupId = 'blob', expected 'web'" `
  'The required web subresource must be explicit.'

$wrongTarget = Invoke-Scenario -Overrides @{
  OriginPrivateLinkId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/comic/providers/Microsoft.Storage/storageAccounts/wrong'
}
Assert-True $wrongTarget.Threw 'Private Link to a different Storage account must fail.'
Assert-Contains $wrongTarget.Text 'afd.origin.privateLink target =' `
  'The exact Storage Private Link target must be checked.'

$noStorageApproval = Invoke-Scenario -Overrides @{ StoragePeStatus = 'Pending' }
Assert-True $noStorageApproval.Threw 'Storage without an Approved PE must fail.'
Assert-Contains $noStorageApproval.Text 'storage.privateEndpointConnections has no Approved/Succeeded connection' `
  'Missing Storage PE approval must be explicit.'

$storagePeNotReady = Invoke-Scenario -Overrides @{ StoragePeProvisioningState = 'Creating' }
Assert-True $storagePeNotReady.Threw 'Approved but unprovisioned Storage PE must fail.'
Assert-Contains $storagePeNotReady.Text 'has no Approved/Succeeded connection' `
  'Storage PE provisioning drift must be explicit.'

$httpOutage = Invoke-Scenario -Overrides @{ HttpStatusCode = 404 }
Assert-True $httpOutage.Threw 'Endpoint Enabled with Front Door 404 responses must fail.'
Assert-Contains $httpOutage.Text 'Front Door content probes failed' `
  'The Automation job must report data-plane failures.'

$failedBaselineMustNotPurge = Invoke-Scenario -Overrides @{
  EndpointEnabledState = 'Disabled'
  OriginPrivateLinkStatus = 'Pending'
  PurgeOnRepair = $true
}
Assert-True $failedBaselineMustNotPurge.Threw 'Broken Private Link must fail even if endpoint repair succeeds.'
Assert-Equal $failedBaselineMustNotPurge.PurgeCalls 0 `
  'The Automation runbook must not purge while any private baseline check is failing.'

Write-Host 'PASS: Repair-StorageHealth private baseline scenarios'
