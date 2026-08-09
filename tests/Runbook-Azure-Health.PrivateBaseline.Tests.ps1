[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$runbookPath = (Resolve-Path -LiteralPath (
  Join-Path $PSScriptRoot '..\scripts\runbook-azure-health.ps1'
)).Path
$harnessPath = (Resolve-Path -LiteralPath (
  Join-Path $PSScriptRoot 'Runbook-Azure-Health.MockHarness.ps1'
)).Path
$pwshPath = (Get-Command pwsh -ErrorAction Stop).Source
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

function Invoke-Scenario {
  param([hashtable]$Overrides = @{})

  $scenario = [ordered]@{
    repair                      = $false
    storageId                   = $storageId
    publicNetworkAccess         = 'Disabled'
    allowSharedKeyAccess        = $false
    allowBlobPublicAccess       = $false
    persistStorageHardening     = $true
    webEndpoint                 = $webEndpoint
    storagePeStatus             = 'Approved'
    storagePeProvisioningState  = 'Succeeded'
    profileSku                  = 'Premium_AzureFrontDoor'
    profileProvisioningState    = 'Succeeded'
    originEnabledState          = 'Enabled'
    originProvisioningState     = 'Succeeded'
    originHost                  = $webHost
    originHostHeader            = $webHost
    originGroupId               = 'web'
    originPrivateLinkId         = $storageId
    originPrivateLinkStatus     = 'Approved'
    endpointEnabledState        = 'Enabled'
    endpointProvisioningState   = 'Succeeded'
    persistEndpointRepair       = $true
  }
  foreach ($key in $Overrides.Keys) { $scenario[$key] = $Overrides[$key] }

  $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
  $startInfo.FileName = $pwshPath
  $startInfo.UseShellExecute = $false
  $startInfo.RedirectStandardOutput = $true
  $startInfo.RedirectStandardError = $true
  $startInfo.ArgumentList.Add('-NoLogo')
  $startInfo.ArgumentList.Add('-NoProfile')
  $startInfo.ArgumentList.Add('-File')
  $startInfo.ArgumentList.Add($harnessPath)
  $startInfo.ArgumentList.Add('-RunbookPath')
  $startInfo.ArgumentList.Add($runbookPath)
  $startInfo.Environment['COMIC_RUNBOOK_MOCK_SCENARIO'] = ($scenario | ConvertTo-Json -Depth 10 -Compress)

  $process = [System.Diagnostics.Process]::new()
  $process.StartInfo = $startInfo
  [void]$process.Start()
  $stdoutTask = $process.StandardOutput.ReadToEndAsync()
  $stderrTask = $process.StandardError.ReadToEndAsync()
  $process.WaitForExit()
  $stdout = $stdoutTask.GetAwaiter().GetResult()
  $stderr = $stderrTask.GetAwaiter().GetResult()

  [pscustomobject]@{
    ExitCode = $process.ExitCode
    Text     = ($stdout + "`n" + $stderr).Trim()
  }
}

$healthy = Invoke-Scenario
Assert-Equal $healthy.ExitCode 0 'The CLI health runbook must pass a complete private baseline.'
Assert-Contains $healthy.Text '[ok]    storage.publicNetworkAccess - Disabled.' `
  'The CLI runbook must expect public network access to be disabled.'
Assert-Contains $healthy.Text '[ok]    afd.profile.sku - Premium_AzureFrontDoor.' `
  'The CLI runbook must require Premium.'
Assert-Contains $healthy.Text '[ok]    afd.origin.privateLink.groupId - web.' `
  'The CLI runbook must require the web subresource.'
Assert-Contains $healthy.Text '[ok]    afd.origin.privateLink.status - Approved.' `
  'The CLI runbook must accept an explicitly Approved AFD Private Link.'
Assert-NotContains $healthy.Text '[mock-mutation]' 'Check mode must stay read-only.'

$hardened = Invoke-Scenario -Overrides @{
  repair                  = $true
  publicNetworkAccess     = 'Enabled'
  allowSharedKeyAccess    = $true
  allowBlobPublicAccess   = $true
}
Assert-Equal $hardened.ExitCode 0 'Persisted private hardening must pass.'
Assert-Contains $hardened.Text '--public-network-access Disabled' `
  'Repair must disable public network access.'
Assert-Contains $hardened.Text '--allow-shared-key-access false' 'Repair must disable Shared Key.'
Assert-Contains $hardened.Text '--allow-blob-public-access false' 'Repair must disable anonymous Blob access.'
Assert-NotContains $hardened.Text '--public-network-access Enabled' `
  'No repair path may enable public network access.'
Assert-Contains $hardened.Text '[fixed] storage.security' `
  'Storage hardening must be verified before reporting fixed.'

$rewrite = Invoke-Scenario -Overrides @{
  repair                    = $true
  publicNetworkAccess       = 'Enabled'
  allowSharedKeyAccess      = $true
  allowBlobPublicAccess     = $true
  persistStorageHardening   = $false
}
Assert-Equal $rewrite.ExitCode 1 'Unpersisted private hardening must fail.'
Assert-Contains $rewrite.Text 'hardening request returned success but did not persist' `
  'The CLI runbook must verify hardening postconditions.'
Assert-NotContains $rewrite.Text '[fixed] storage.security' `
  'Unpersisted hardening must never be reported fixed.'

$standard = Invoke-Scenario -Overrides @{ profileSku = 'Standard_AzureFrontDoor' }
Assert-Equal $standard.ExitCode 1 'Standard Front Door must fail.'
Assert-Contains $standard.Text "expected 'Premium_AzureFrontDoor'" 'Expected tier must be explicit.'
Assert-NotContains $standard.Text '[mock-mutation]' 'Architecture drift must not trigger an implicit upgrade.'

$pendingOrigin = Invoke-Scenario -Overrides @{ originPrivateLinkStatus = 'Pending' }
Assert-Equal $pendingOrigin.ExitCode 1 'Pending AFD Private Link must fail.'
Assert-Contains $pendingOrigin.Text "expected 'Approved' when reported" 'AFD approval drift must be explicit.'
Assert-NotContains $pendingOrigin.Text 'private-endpoint-connection approve' `
  'The runbook must not approve Private Link itself.'

$unreportedOriginStatus = Invoke-Scenario -Overrides @{ originPrivateLinkStatus = $null }
Assert-Equal $unreportedOriginStatus.ExitCode 0 `
  'An unreported AFD status must be corroborated by the exact origin and Approved/Succeeded Storage PEC, not treated as failure by itself.'
Assert-Contains $unreportedOriginStatus.Text 'not reported by ARM' `
  'The indeterminate ARM status must remain visible to operators.'

$wrongTarget = Invoke-Scenario -Overrides @{
  originPrivateLinkId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/comic/providers/Microsoft.Storage/storageAccounts/wrong'
}
Assert-Equal $wrongTarget.ExitCode 1 'Private Link to a different Storage account must fail.'
Assert-Contains $wrongTarget.Text '[fail]  afd.origin.privateLink.target' `
  'The exact Storage Private Link target must be checked.'

$noStorageApproval = Invoke-Scenario -Overrides @{ storagePeStatus = 'Pending' }
Assert-Equal $noStorageApproval.ExitCode 1 'Storage without an Approved PE must fail.'
Assert-Contains $noStorageApproval.Text 'no Approved/Succeeded connection' 'Storage PE approval drift must be explicit.'

$storagePeNotReady = Invoke-Scenario -Overrides @{ storagePeProvisioningState = 'Creating' }
Assert-Equal $storagePeNotReady.ExitCode 1 'Approved but unprovisioned Storage PE must fail.'
Assert-Contains $storagePeNotReady.Text 'no Approved/Succeeded connection' `
  'Storage PE provisioning drift must be explicit.'

Write-Host 'PASS: runbook-azure-health private baseline scenarios'
