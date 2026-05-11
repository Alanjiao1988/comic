param(
  [string]$StorageAccountName = "comicreader199280",
  [string]$SourcePath = "$PSScriptRoot\..\site"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $SourcePath)) {
  throw "Site folder not found: $SourcePath"
}

$container = '$web'

az storage blob upload-batch `
  --account-name $StorageAccountName `
  --auth-mode login `
  --destination $container `
  --source $SourcePath `
  --overwrite true `
  -o table
