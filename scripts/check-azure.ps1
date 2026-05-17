param(
  [string]$ResourceGroup = "comic",
  [string]$StorageAccountName = "comicreader199280",
  [string]$WebsiteUrl = "https://comicreader199280.z7.web.core.windows.net/"
)

$ErrorActionPreference = "Stop"

function Assert-Ok {
  param(
    [bool]$Condition,
    [string]$Message
  )

  if (-not $Condition) {
    throw $Message
  }
}

function Invoke-JsonAz {
  param([string[]]$Arguments)

  $raw = & az @Arguments -o json
  if ($LASTEXITCODE -ne 0) {
    throw "az command failed: az $($Arguments -join ' ')"
  }
  return $raw | ConvertFrom-Json
}

$account = Invoke-JsonAz @(
  "storage", "account", "show",
  "--name", $StorageAccountName,
  "--resource-group", $ResourceGroup,
  "--query", "{publicNetworkAccess:publicNetworkAccess, defaultAction:networkRuleSet.defaultAction, web:primaryEndpoints.web}"
)

Assert-Ok ($account.publicNetworkAccess -eq "Enabled") "Storage publicNetworkAccess is $($account.publicNetworkAccess), expected Enabled."
Assert-Ok ($account.defaultAction -eq "Allow") "Storage network defaultAction is $($account.defaultAction), expected Allow."
Assert-Ok (-not [string]::IsNullOrWhiteSpace($account.web)) "Storage static website endpoint is missing."

$staticWebsite = Invoke-JsonAz @(
  "storage", "blob", "service-properties", "show",
  "--account-name", $StorageAccountName,
  "--auth-mode", "login",
  "--query", "staticWebsite"
)

Assert-Ok ($staticWebsite.enabled -eq $true) "Static Website is not enabled."
Assert-Ok ($staticWebsite.indexDocument -eq "index.html") "Static Website indexDocument is $($staticWebsite.indexDocument), expected index.html."
Assert-Ok ($staticWebsite.errorDocument_404Path -eq "404.html") "Static Website 404 document is $($staticWebsite.errorDocument_404Path), expected 404.html."

$requiredBlobs = @(
  "index.html",
  "app.js",
  "styles.css",
  "sw.js",
  "assets/seven-wonders/pdf/sky-garden.pdf",
  "assets/seven-wonders/pdf/olympia.pdf",
  "assets/seven-wonders/pdf/artemis-temple.pdf",
  "assets/seven-wonders/pdf/mausoleum.pdf",
  "assets/seven-wonders/pdf/rhodes.pdf",
  "assets/seven-wonders/pdf/alexandria.pdf",
  "assets/seven-wonders/pdf/new-journey.pdf",
  "assets/seven-wonders/sky-garden/page-16.jpg",
  "assets/seven-wonders/sky-garden/page-17.jpg",
  "assets/seven-wonders/olympia/cover.jpg",
  "assets/seven-wonders/olympia/page-12.jpg",
  "assets/seven-wonders/olympia/page-14.jpg",
  "assets/seven-wonders/artemis-temple/page-02.jpg",
  "assets/seven-wonders/artemis-temple/page-06.jpg",
  "assets/seven-wonders/artemis-temple/page-12.jpg",
  "assets/seven-wonders/artemis-temple/page-15.jpg",
  "assets/seven-wonders/artemis-temple/page-16.jpg",
  "assets/seven-wonders/mausoleum/page-16.jpg",
  "assets/seven-wonders/rhodes/cover.jpg",
  "assets/seven-wonders/rhodes/page-17.jpg",
  "assets/seven-wonders/rhodes/page-24.jpg",
  "assets/seven-wonders/alexandria/cover.jpg",
  "assets/seven-wonders/alexandria/page-22.jpg",
  "assets/seven-wonders/alexandria/page-24.jpg",
  "assets/seven-wonders/new-journey/cover.jpg",
  "assets/seven-wonders/new-journey/page-16.jpg"
)

foreach ($blobName in $requiredBlobs) {
  $exists = & az storage blob exists `
    --account-name $StorageAccountName `
    --auth-mode login `
    --container-name '$web' `
    --name $blobName `
    --query "exists" `
    -o tsv
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to check blob existence: $blobName"
  }
  Assert-Ok ($exists -eq "true") "Required blob is missing from `$web: $blobName"
}

$baseUrl = $WebsiteUrl.TrimEnd("/")
$stamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$httpChecks = @(
  @{ Url = $baseUrl; Contains = "<!doctype html>" },
  @{ Url = "$baseUrl/"; Contains = "<!doctype html>" },
  @{ Url = "$baseUrl/index.html"; Contains = "<!doctype html>" },
  @{ Url = "$baseUrl/app.js"; Contains = "星空指引新的旅程" },
  @{ Url = "$baseUrl/sw.js"; Contains = "comic-reader-20260517-new-journey-v1" },
  @{ Url = "$baseUrl/assets/seven-wonders/pdf/sky-garden.pdf"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/pdf/olympia.pdf"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/pdf/artemis-temple.pdf"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/pdf/mausoleum.pdf"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/pdf/rhodes.pdf"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/pdf/alexandria.pdf"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/pdf/new-journey.pdf"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/sky-garden/page-16.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/sky-garden/page-17.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/olympia/cover.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/olympia/page-12.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/olympia/page-14.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/artemis-temple/page-02.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/artemis-temple/page-06.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/artemis-temple/page-12.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/artemis-temple/page-15.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/artemis-temple/page-16.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/mausoleum/page-16.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/rhodes/cover.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/rhodes/page-17.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/rhodes/page-24.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/alexandria/cover.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/alexandria/page-22.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/alexandria/page-24.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/new-journey/cover.jpg"; Contains = $null },
  @{ Url = "$baseUrl/assets/seven-wonders/new-journey/page-16.jpg"; Contains = $null }
)

foreach ($check in $httpChecks) {
  $probeUrl = "$($check.Url)?health=$stamp"
  $method = if ($check.Contains) { "Get" } else { "Head" }
  $response = Invoke-WebRequest -Uri $probeUrl -UseBasicParsing -Method $method -TimeoutSec 30
  Assert-Ok ([int]$response.StatusCode -eq 200) "HTTP check failed: $($check.Url) returned $($response.StatusCode)."
  if ($check.Contains) {
    Assert-Ok ($response.Content.Contains($check.Contains)) "HTTP content check failed: $($check.Url) did not contain expected marker."
  }
}

Write-Host "Azure Static Website health check passed: $baseUrl"
