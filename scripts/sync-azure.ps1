param(
  [string]$ResourceGroup = "comic",
  [string]$StorageAccountName = "comicreader199280",
  [string]$SourcePath = "$PSScriptRoot\..\site",
  [string]$OriginWebsiteUrl = "https://comicreader199280.z7.web.core.windows.net/",
  [string]$FrontDoorProfileName = "comicreader-afd",
  [string]$FrontDoorEndpointName = "comicreader199280-cn",
  [string]$FrontDoorUrl = "https://comicreader199280-cn-fwa9hjdpdpbkdpb0.b02.azurefd.net/",
  [switch]$SkipFrontDoorPurge
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $SourcePath)) {
  throw "Site folder not found: $SourcePath"
}

$container = '$web'

# --- precheck + autorepair -------------------------------------------------
# Runs the health runbook in -Repair mode against the platform-level settings
# that have historically drifted on us (publicNetworkAccess flipped by
# Defender / Policy auto-remediation, static website disabled, AFD endpoint
# stopped). SkipHttpProbe because we haven't deployed yet — HTTP probes
# happen at the end via check-azure.ps1.
& "$PSScriptRoot\runbook-azure-health.ps1" `
  -ResourceGroup $ResourceGroup `
  -StorageAccountName $StorageAccountName `
  -FrontDoorProfileName $FrontDoorProfileName `
  -FrontDoorEndpointName $FrontDoorEndpointName `
  -FrontDoorUrl $FrontDoorUrl `
  -OriginWebsiteUrl $OriginWebsiteUrl `
  -Repair `
  -SkipHttpProbe
if ($LASTEXITCODE -ne 0) {
  throw "Pre-deploy runbook (runbook-azure-health.ps1 -Repair) reported failures it could not fix. Aborting deploy."
}

az storage account update `
  --name $StorageAccountName `
  --resource-group $ResourceGroup `
  --public-network-access Enabled `
  -o none

az storage blob service-properties update `
  --account-name $StorageAccountName `
  --auth-mode login `
  --static-website `
  --index-document index.html `
  --404-document 404.html `
  -o none

az storage blob upload-batch `
  --account-name $StorageAccountName `
  --auth-mode login `
  --destination $container `
  --source $SourcePath `
  --overwrite true `
  -o table

if (-not $SkipFrontDoorPurge -and
    -not [string]::IsNullOrWhiteSpace($FrontDoorProfileName) -and
    -not [string]::IsNullOrWhiteSpace($FrontDoorEndpointName)) {
  az afd endpoint purge `
    --resource-group $ResourceGroup `
    --profile-name $FrontDoorProfileName `
    --endpoint-name $FrontDoorEndpointName `
    --content-paths "/*" `
    -o none
  if ($LASTEXITCODE -ne 0) {
    throw "Front Door purge failed for endpoint: $FrontDoorEndpointName"
  }
}

$primaryWebsiteUrl = $OriginWebsiteUrl
$optionalWebsiteUrls = @()
if (-not [string]::IsNullOrWhiteSpace($FrontDoorUrl)) {
  $primaryWebsiteUrl = $FrontDoorUrl
  if (-not [string]::IsNullOrWhiteSpace($OriginWebsiteUrl) -and $OriginWebsiteUrl -ne $FrontDoorUrl) {
    $optionalWebsiteUrls += $OriginWebsiteUrl
  }
}

& "$PSScriptRoot\check-azure.ps1" `
  -ResourceGroup $ResourceGroup `
  -StorageAccountName $StorageAccountName `
  -WebsiteUrl $primaryWebsiteUrl `
  -OptionalWebsiteUrls $optionalWebsiteUrls
