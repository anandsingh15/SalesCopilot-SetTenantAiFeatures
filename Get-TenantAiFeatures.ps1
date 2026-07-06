<#
.SYNOPSIS
    Reads current tenant-level AI Features settings for Copilot for Sales.

.DESCRIPTION
    Acquires a delegated user token (via Get-SpUserToken.ps1) and calls
    GET /api/data/settings/tenant to retrieve current tenant settings.

.PARAMETER BaseUrl
    The Copilot for Sales service base URL. Defaults to the NAM region host.

.PARAMETER TenantId
    AAD tenant to authenticate against. Defaults to 'organizations'; pass your tenant
    id to target a specific tenant.

.EXAMPLE
    .\Get-TenantAiFeatures.ps1

.EXAMPLE
    .\Get-TenantAiFeatures.ps1 -TenantId <tenant-id> -BaseUrl 'https://nam.vivasales.dynamics.com'
#>
[CmdletBinding()]
param(
    [string]$BaseUrl = 'https://nam.vivasales.dynamics.com',

    [string]$TenantId = 'organizations'
)

$ErrorActionPreference = 'Stop'

$BaseUrl = $BaseUrl.TrimEnd('/')
$endpoint = "$BaseUrl/api/data/settings/tenant"
$tokenScript = Join-Path $PSScriptRoot 'Get-SpUserToken.ps1'

# Acquire the user token (cached; only prompts on first use or after expiry).
$token = & $tokenScript -TenantId $TenantId
if ([string]::IsNullOrWhiteSpace($token)) {
    throw 'Failed to acquire an access token.'
}

Write-Host "GET $endpoint" -ForegroundColor Cyan

$requestParams = @{
    Uri = $endpoint
    Method = 'Get'
    Headers = @{ Authorization = "Bearer $token" }
}
if ((Get-Command Invoke-WebRequest).Parameters.ContainsKey('UseBasicParsing')) {
    $requestParams.UseBasicParsing = $true
}

$response = Invoke-WebRequest @requestParams

Write-Host "`nStatus: $($response.StatusCode) $($response.StatusDescription)" -ForegroundColor Green
if ($response.Content) {
    Write-Host $response.Content
}
