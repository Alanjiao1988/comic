[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$paths = @(
  Join-Path $repoRoot 'scripts\automation\Repair-StorageHealth.ps1'
  Join-Path $repoRoot 'scripts\runbook-azure-health.ps1'
)

function Assert-True {
  param([bool]$Condition, [string]$Message)
  if (-not $Condition) { throw $Message }
}

function Assert-Match {
  param([string]$Text, [string]$Pattern, [string]$Message)
  Assert-True -Condition ([regex]::IsMatch($Text, $Pattern)) -Message $Message
}

function Assert-NotMatch {
  param([string]$Text, [string]$Pattern, [string]$Message)
  Assert-True -Condition (-not [regex]::IsMatch($Text, $Pattern)) -Message $Message
}

foreach ($path in $paths) {
  $tokens = $null
  $parseErrors = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile(
    $path, [ref]$tokens, [ref]$parseErrors
  )
  Assert-True ($parseErrors.Count -eq 0) "$path must parse without PowerShell syntax errors."

  $source = Get-Content -LiteralPath $path -Raw
  Assert-NotMatch $source '(?i)(?:-PublicNetworkAccess|--public-network-access)\s+["'']?Enabled' `
    "$path must never enable Storage public network access."
  Assert-NotMatch $source '(?i)private-endpoint-connection\s+approve|Approve-AzPrivateEndpointConnection' `
    "$path must never auto-approve a private endpoint."
  Assert-NotMatch $source '(?i)afd\s+profile\s+upgrade|/upgrade\?api-version=' `
    "$path must never auto-upgrade Front Door."
  Assert-Match $source 'Premium_AzureFrontDoor' "$path must enforce Front Door Premium."
  Assert-Match $source '(?i)(groupId|group\.id).{0,80}web|expected.{0,5}web' `
    "$path must enforce the Storage static website web subresource."
  Assert-Match $source '(?i)privateLink.{0,80}Approved|expected.{0,5}Approved' `
    "$path must enforce Approved Private Link state."
  Assert-Match $source '(?i)privateEndpointConnections' `
    "$path must check Storage private endpoint connections."
}

$cliSource = Get-Content -LiteralPath $paths[1] -Raw
Assert-NotMatch $cliSource '(?i)Test-LiveHttp\s+-BaseUrl\s+\$OriginWebsiteUrl' `
  'The private Storage origin must not be probed over the public internet.'
Assert-NotMatch $cliSource '(?i)storage\s*["''],\s*["'']blob\s*["''],\s*["'']service-properties' `
  'The health runbook must not rely on public Storage data-plane access.'

$syncPath = Join-Path $repoRoot 'scripts\sync-azure.ps1'
$checkPath = Join-Path $repoRoot 'scripts\check-azure.ps1'
foreach ($path in @($syncPath, $checkPath)) {
  $tokens = $null
  $parseErrors = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile(
    $path, [ref]$tokens, [ref]$parseErrors
  )
  Assert-True ($parseErrors.Count -eq 0) "$path must parse without PowerShell syntax errors."
  $source = Get-Content -LiteralPath $path -Raw
  Assert-NotMatch $source '(?i)--public-network-access\s+["'']?Enabled' `
    "$path must never enable Storage public network access."
  Assert-Match $source '(?i)SubscriptionId' "$path must use an explicit subscription."
}

$syncSource = Get-Content -LiteralPath $syncPath -Raw
Assert-Match $syncSource '(?i)storage\s+container\s+exists' `
  'sync-azure must fail closed unless the blob private data plane is reachable.'
Assert-Match $syncSource '(?i)private worker connected to an approved.*blob.*private endpoint' `
  'sync-azure must explain the required private deployment path.'
Assert-NotMatch $syncSource '(?i)storage\s+blob\s+service-properties\s+update' `
  'sync-azure must not depend on changing Static Website settings from a public runner.'

$checkSource = Get-Content -LiteralPath $checkPath -Raw
Assert-Match $checkSource '(?i)publicNetworkAccess.{0,120}Disabled' `
  'check-azure must enforce disabled Storage public access.'
Assert-Match $checkSource '(?i)allowSharedKeyAccess.{0,120}false' `
  'check-azure must enforce disabled Shared Key access.'
Assert-Match $checkSource '(?i)allowBlobPublicAccess.{0,120}false' `
  'check-azure must enforce disabled anonymous Blob access.'
Assert-Match $checkSource 'Premium_AzureFrontDoor' `
  'check-azure must enforce Front Door Premium.'
Assert-Match $checkSource '(?i)privateLink(?:\.status|Status).{0,120}Approved' `
  'check-azure must enforce Approved Front Door Private Link state.'
Assert-Match $checkSource '(?i)Private Storage origin is publicly reachable' `
  'check-azure must fail if the direct Storage origin becomes public.'
Assert-NotMatch $checkSource '(?i)storage\s*["''],\s*["'']blob\s*["''],\s*["'']service-properties|storage\s+blob\s+exists' `
  'check-azure must validate assets through Front Door, not the blocked Storage data plane.'

Write-Host 'PASS: Runbook private-baseline static safety assertions'
