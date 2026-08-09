param(
  [string]$SubscriptionId = "efc6ab66-fa38-4648-be7e-d339a1181fc9",
  [string]$ResourceGroup = "comic",
  [string]$StorageAccountName = "comicreader199280",
  [string]$FrontDoorProfileName = "comicreader-afd",
  [string]$FrontDoorEndpointName = "comicreader199280-cn",
  [string]$OriginGroupName = "static-web-origin-group",
  [string]$OriginName = "azure-static-website",
  [string]$WebsiteUrl = "https://comicreader199280-cn-fwa9hjdpdpbkdpb0.b02.azurefd.net/",
  [string[]]$AdditionalWebsiteUrls = @(),
  [string[]]$OptionalWebsiteUrls = @(),
  [string[]]$PrivateOriginUrls = @("https://comicreader199280.z7.web.core.windows.net/")
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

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

  $raw = & az @Arguments --subscription $SubscriptionId -o json
  if ($LASTEXITCODE -ne 0) {
    throw "az command failed: az $($Arguments -join ' ')"
  }
  return $raw | ConvertFrom-Json
}

$account = Invoke-JsonAz @(
  "storage", "account", "show",
  "--name", $StorageAccountName,
  "--resource-group", $ResourceGroup,
  "--query", "{publicNetworkAccess:publicNetworkAccess, allowSharedKeyAccess:allowSharedKeyAccess, allowBlobPublicAccess:allowBlobPublicAccess, web:primaryEndpoints.web, provisioningState:provisioningState, privateEndpointConnections:privateEndpointConnections}"
)

Assert-Ok ($account.provisioningState -eq "Succeeded") "Storage provisioningState is $($account.provisioningState), expected Succeeded."
Assert-Ok ($account.publicNetworkAccess -eq "Disabled") "Storage publicNetworkAccess is $($account.publicNetworkAccess), expected Disabled."
Assert-Ok ($account.allowSharedKeyAccess -eq $false) "Storage allowSharedKeyAccess is $($account.allowSharedKeyAccess), expected false."
Assert-Ok ($account.allowBlobPublicAccess -eq $false) "Storage allowBlobPublicAccess is $($account.allowBlobPublicAccess), expected false."
Assert-Ok (-not [string]::IsNullOrWhiteSpace($account.web)) "Storage static website endpoint is missing."

$profile = Invoke-JsonAz @(
  "afd", "profile", "show",
  "--resource-group", $ResourceGroup,
  "--profile-name", $FrontDoorProfileName
)
Assert-Ok ($profile.sku.name -eq "Premium_AzureFrontDoor") "Front Door SKU is $($profile.sku.name), expected Premium_AzureFrontDoor."
Assert-Ok ($profile.provisioningState -eq "Succeeded") "Front Door provisioningState is $($profile.provisioningState), expected Succeeded."

$endpoint = Invoke-JsonAz @(
  "afd", "endpoint", "show",
  "--resource-group", $ResourceGroup,
  "--profile-name", $FrontDoorProfileName,
  "--endpoint-name", $FrontDoorEndpointName
)
Assert-Ok ($endpoint.enabledState -eq "Enabled") "Front Door endpoint enabledState is $($endpoint.enabledState), expected Enabled."
Assert-Ok ($endpoint.provisioningState -eq "Succeeded") "Front Door endpoint provisioningState is $($endpoint.provisioningState), expected Succeeded."

$storageResourceId = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Storage/storageAccounts/$StorageAccountName"
$originUrl = "https://management.azure.com/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Cdn/profiles/$FrontDoorProfileName/originGroups/$OriginGroupName/origins/$($OriginName)?api-version=2025-04-15"
$origin = Invoke-JsonAz @(
  "rest", "--method", "get", "--url", $originUrl
)
$originProperties = $origin.properties
$expectedOriginHost = ([uri]$account.web).Host
$privateLink = $originProperties.sharedPrivateLinkResource

Assert-Ok ($originProperties.enabledState -eq "Enabled") "Front Door origin enabledState is $($originProperties.enabledState), expected Enabled."
Assert-Ok ($originProperties.provisioningState -eq "Succeeded") "Front Door origin provisioningState is $($originProperties.provisioningState), expected Succeeded."
Assert-Ok ($originProperties.hostName -eq $expectedOriginHost) "Front Door origin hostName is $($originProperties.hostName), expected $expectedOriginHost."
Assert-Ok ($originProperties.originHostHeader -eq $expectedOriginHost) "Front Door originHostHeader is $($originProperties.originHostHeader), expected $expectedOriginHost."
Assert-Ok ($privateLink.groupId -eq "web") "Front Door Private Link groupId is $($privateLink.groupId), expected web."
Assert-Ok ($privateLink.privateLink.id.TrimEnd("/").ToLowerInvariant() -eq $storageResourceId.ToLowerInvariant()) "Front Door Private Link targets $($privateLink.privateLink.id), expected $storageResourceId."
$privateLinkStatus = [string]$privateLink.status
if ([string]::IsNullOrWhiteSpace($privateLinkStatus)) {
  Write-Warning "Front Door Private Link status is not reported by ARM; Storage PEC and end-to-end HTTP checks remain mandatory."
} else {
  Assert-Ok ($privateLinkStatus -eq "Approved") "Front Door Private Link status is $privateLinkStatus, expected Approved when reported."
}

$privateEndpointConnections = @($account.privateEndpointConnections)
$approvedPrivateEndpointConnections = @(
  $privateEndpointConnections |
    Where-Object {
      $_.privateLinkServiceConnectionState.status -eq "Approved" -and
      $_.provisioningState -eq "Succeeded"
    }
)
Assert-Ok ($approvedPrivateEndpointConnections.Count -ge 1) "Storage has no Approved/Succeeded private endpoint connection."

$relativeHttpChecks = @(
  @{ Path = ""; Contains = "<!doctype html>" },
  @{ Path = "/"; Contains = "<!doctype html>" },
  @{ Path = "/index.html"; Contains = "<!doctype html>" },
  @{ Path = "/app.js"; Contains = "星空指引新的旅程" },
  @{ Path = "/sw.js"; Contains = "comic-reader-20260624-scrolltop-v7" },
  @{ Path = "/assets/seven-wonders/pdf/sky-garden.pdf"; Contains = $null },
  @{ Path = "/assets/seven-wonders/pdf/olympia.pdf"; Contains = $null },
  @{ Path = "/assets/seven-wonders/pdf/artemis-temple.pdf"; Contains = $null },
  @{ Path = "/assets/seven-wonders/pdf/mausoleum.pdf"; Contains = $null },
  @{ Path = "/assets/seven-wonders/pdf/rhodes.pdf"; Contains = $null },
  @{ Path = "/assets/seven-wonders/pdf/alexandria.pdf"; Contains = $null },
  @{ Path = "/assets/seven-wonders/pdf/new-journey.pdf"; Contains = $null },
  @{ Path = "/assets/seven-wonders/sky-garden/page-16.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/sky-garden/page-17.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/olympia/cover.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/olympia/page-12.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/olympia/page-14.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/artemis-temple/page-02.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/artemis-temple/page-06.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/artemis-temple/page-12.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/artemis-temple/page-15.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/artemis-temple/page-16.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/mausoleum/page-16.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/rhodes/cover.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/rhodes/page-17.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/rhodes/page-24.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/alexandria/cover.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/alexandria/page-22.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/alexandria/page-24.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/new-journey/cover.jpg"; Contains = $null },
  @{ Path = "/assets/seven-wonders/new-journey/page-16.jpg"; Contains = $null }
)

function Test-WebsiteHttpChecks {
  param(
    [string]$BaseWebsiteUrl,
    [string]$Label,
    [switch]$Optional
  )

  $baseUrl = $BaseWebsiteUrl.TrimEnd("/")
  $stamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()

  foreach ($check in $relativeHttpChecks) {
    $url = "$baseUrl$($check.Path)"
    $probeUrl = "{0}?health={1}" -f $url, $stamp
    $method = if ($check.Contains) { "Get" } else { "Head" }
    try {
      $response = Invoke-WebRequest -Uri $probeUrl -UseBasicParsing -Method $method -TimeoutSec 30
    } catch {
      $message = "$Label HTTP check failed: $url could not be reached. $($_.Exception.Message)"
      if ($Optional) {
        Write-Warning $message
        return $false
      }
      throw $message
    }
    Assert-Ok ([int]$response.StatusCode -eq 200) "$Label HTTP check failed: $url returned $($response.StatusCode)."
    if ($check.Contains) {
      Assert-Ok ($response.Content.Contains($check.Contains)) "$Label HTTP content check failed: $url did not contain expected marker."
    }
  }

  Write-Host "$Label health check passed: $baseUrl"
  return $true
}

function Test-PrivateOriginBlocked {
  param([Parameter(Mandatory)][string]$BaseWebsiteUrl)

  $baseUrl = $BaseWebsiteUrl.TrimEnd("/")
  $probeUrl = "{0}/?privateOriginHealth={1}" -f $baseUrl, ([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())
  try {
    $response = Invoke-WebRequest `
      -Uri $probeUrl `
      -UseBasicParsing `
      -Method Get `
      -TimeoutSec 30 `
      -SkipHttpErrorCheck
  } catch {
    Write-Host "Private Storage origin is blocked at the network layer: $baseUrl"
    return
  }

  $statusCode = [int]$response.StatusCode
  Assert-Ok (-not ($statusCode -ge 200 -and $statusCode -lt 400)) `
    "Private Storage origin is publicly reachable: $baseUrl returned $statusCode."
  Write-Host "Private Storage origin is not publicly reachable: $baseUrl returned $statusCode."
}

$requiredWebsiteUrls = @($WebsiteUrl)
foreach ($additionalUrl in $AdditionalWebsiteUrls) {
  if (-not [string]::IsNullOrWhiteSpace($additionalUrl)) {
    $requiredWebsiteUrls += $additionalUrl
  }
}

$requiredWebsiteUrls = @($requiredWebsiteUrls |
  Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
  Select-Object -Unique)

for ($i = 0; $i -lt $requiredWebsiteUrls.Count; $i++) {
  $label = if ($i -eq 0) { "Primary website" } else { "Additional website" }
  [void](Test-WebsiteHttpChecks -BaseWebsiteUrl $requiredWebsiteUrls[$i] -Label $label)
}

foreach ($optionalUrl in $OptionalWebsiteUrls) {
  if (-not [string]::IsNullOrWhiteSpace($optionalUrl) -and $requiredWebsiteUrls -notcontains $optionalUrl) {
    [void](Test-WebsiteHttpChecks -BaseWebsiteUrl $optionalUrl -Label "Optional website" -Optional)
  }
}

foreach ($privateOriginUrl in @($PrivateOriginUrls | Select-Object -Unique)) {
  if (-not [string]::IsNullOrWhiteSpace($privateOriginUrl)) {
    Test-PrivateOriginBlocked -BaseWebsiteUrl $privateOriginUrl
  }
}

