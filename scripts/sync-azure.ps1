param(
  [string]$ResourceGroup = "comic",
  [string]$StorageAccountName = "comicreader199280",
  [string]$SourcePath = "$PSScriptRoot\..\site"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $SourcePath)) {
  throw "Site folder not found: $SourcePath"
}

$container = '$web'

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

& "$PSScriptRoot\check-azure.ps1" `
  -ResourceGroup $ResourceGroup `
  -StorageAccountName $StorageAccountName
