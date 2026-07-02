<#
.SYNOPSIS
    Acquires a delegated (user) access token for the Copilot for Sales API using an
    interactive sign-in prompt.

.DESCRIPTION
    Pops an interactive browser sign-in (MSAL) and returns a user access token for the
    Copilot for Sales API. The token is used to authorize calls such as
    POST /api/data/settings/tenant.

    Tokens are cached on disk, so the browser only prompts on first use or after expiry.

.PARAMETER TenantId
    AAD tenant to authenticate against. Defaults to 'organizations', which signs you in
    with the account you choose. Pass your tenant id to target a specific tenant.

.PARAMETER ClientId
    Public client app id used to request the token. Defaults to the well-known
    Microsoft Office public client.

.PARAMETER ApiAppId
    The Copilot for Sales API resource app id. The requested scope is <ApiAppId>/.default.

.PARAMETER CopyToClipboard
    Copies the raw token to the clipboard.

.PARAMETER Decode
    Prints the decoded token header and payload. Encrypted (JWE) tokens cannot be
    decoded client-side; only the header is shown in that case.

.EXAMPLE
    .\Get-SpUserToken.ps1

.EXAMPLE
    $token = .\Get-SpUserToken.ps1 -TenantId <your-tenant-id>
#>
[CmdletBinding()]
param(
    [string]$TenantId = 'organizations',
    # Well-known Microsoft Office first-party public client. It has the native-client
    # redirect URI registered, so interactive sign-in works without registering a
    # custom redirect URI.
    [string]$ClientId = 'd3590ed6-52b3-4102-aeff-aad2292ab01c',
    [string]$ApiAppId = '4787c7ff-7cea-43db-8d0d-919f15c6354b',
    [switch]$CopyToClipboard,
    [switch]$Decode
)

$ErrorActionPreference = 'Stop'

# Ensure MSAL.PS is available (per-user install, no admin required).
if (-not (Get-Module -ListAvailable -Name MSAL.PS)) {
    Write-Host 'Installing MSAL.PS module (current user)...' -ForegroundColor Yellow
    if (-not (Get-PackageProvider -ListAvailable -Name NuGet -ErrorAction SilentlyContinue)) {
        Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
    }
    Install-Module -Name MSAL.PS -Scope CurrentUser -Force -AcceptLicense
}
Import-Module MSAL.PS

# Request the resource (audience) via its app id .default scope.
$scope = "$ApiAppId/.default"

Write-Host "Acquiring user token..." -ForegroundColor Cyan
Write-Host "  Tenant : $TenantId"
Write-Host "  Client : $ClientId"
Write-Host "  Scope  : $scope"

$result = Get-MsalToken `
    -ClientId $ClientId `
    -TenantId $TenantId `
    -Scopes $scope `
    -RedirectUri 'https://login.microsoftonline.com/common/oauth2/nativeclient' `
    -Interactive

$token = $result.AccessToken

if ($Decode) {
    function ConvertFrom-Base64Url([string]$value) {
        $value = $value.Replace('-', '+').Replace('_', '/')
        switch ($value.Length % 4) { 2 { $value += '==' } 3 { $value += '=' } }
        [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($value))
    }
    $parts = $token.Split('.')
    if ($parts.Count -eq 5) {
        # 5 segments => JWE (encrypted). The payload is encrypted for the resource and
        # cannot be decoded client-side.
        Write-Host "`nToken is a JWE (encrypted) — claims cannot be decoded client-side." -ForegroundColor Yellow
        $header = ConvertFrom-Base64Url $parts[0]
        Write-Host "--- JWE Header ---" -ForegroundColor DarkGray
        $header | ConvertFrom-Json | ConvertTo-Json -Depth 5
    }
    else {
        Write-Host "`n--- Header ---" -ForegroundColor DarkGray
        ConvertFrom-Base64Url $parts[0] | ConvertFrom-Json | ConvertTo-Json -Depth 5
        Write-Host "`n--- Payload ---" -ForegroundColor DarkGray
        ConvertFrom-Base64Url $parts[1] | ConvertFrom-Json | ConvertTo-Json -Depth 5
    }
}

Write-Host "`nToken expires: $($result.ExpiresOn.LocalDateTime)" -ForegroundColor Green

if ($CopyToClipboard) {
    $token | Set-Clipboard
    Write-Host 'Token copied to clipboard.' -ForegroundColor Green
}

# Return the raw token so it can be captured: $t = .\Get-SpUserToken.ps1
return $token
