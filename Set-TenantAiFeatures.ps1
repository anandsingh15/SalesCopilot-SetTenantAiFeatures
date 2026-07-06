<#
.SYNOPSIS
    Sets the tenant-level AIFeatures settings for Copilot for Sales.

.DESCRIPTION
    Acquires a delegated user token (via Get-SpUserToken.ps1) and calls
    POST /api/data/settings/tenant to store the tenant AIFeatures setting.
    The tenant is derived from the token's 'tid' claim server-side, so it is not
    sent in the body.

.PARAMETER IsEnabled
    Required. Whether AI features are enabled (true) or disabled (false).

.PARAMETER UserGroupSettingsEnabled
    Optional. Whether user group settings are enabled (true) or disabled (false).
    When set to true, UserGroupDetails is required.

.PARAMETER UserGroupDetails
    Optional. Array of objects with id and name properties for the security groups
    allowed by user group settings.

.PARAMETER BaseUrl
    The Copilot for Sales service base URL. Defaults to the NAM region host.

.PARAMETER TenantId
    AAD tenant to authenticate against. Defaults to 'organizations'; pass your tenant
    id to target a specific tenant.

.EXAMPLE
    .\Set-TenantAiFeatures.ps1 -IsEnabled $true

.EXAMPLE
    .\Set-TenantAiFeatures.ps1 -TenantId <tenant-id> -IsEnabled $false

.EXAMPLE
    $groups = @(
        @{ id = '75af1ca3-66db-4227-8bc4-b81239f3e240'; name = 'AgentTechgroup' },
        @{ id = '918a06ef-5e8e-4f05-9bc3-a39a9c941afe'; name = 'ftbootcamp-ecommerceadmins' }
    )
    .\Set-TenantAiFeatures.ps1 -IsEnabled $true -UserGroupSettingsEnabled $true -UserGroupDetails $groups
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [bool]$IsEnabled,

    [Nullable[bool]]$UserGroupSettingsEnabled,

    [object[]]$UserGroupDetails,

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

if ($UserGroupSettingsEnabled -eq $true -and (-not $UserGroupDetails -or $UserGroupDetails.Count -eq 0)) {
    throw 'UserGroupDetails is required when UserGroupSettingsEnabled is true.'
}

$aiFeatures = @{
    settingValue = @{
        isEnabled = $IsEnabled
    }
}

if ($null -ne $UserGroupSettingsEnabled) {
    $groupDetails = @()

    if ($UserGroupDetails) {
        foreach ($group in $UserGroupDetails) {
            if ($group -is [System.Collections.IDictionary]) {
                $groupId = $group['id']
                $groupName = $group['name']
            }
            else {
                $groupId = $group.PSObject.Properties['id'].Value
                $groupName = $group.PSObject.Properties['name'].Value
            }

            if ([string]::IsNullOrWhiteSpace([string]$groupId)) {
                throw 'Each UserGroupDetails item must include a non-empty id property.'
            }

            if ([string]::IsNullOrWhiteSpace([string]$groupName)) {
                throw 'Each UserGroupDetails item must include a non-empty name property.'
            }

            $groupDetails += @{
                id = [string]$groupId
                name = [string]$groupName
            }
        }
    }

    $userGroupSetting = @{
        settingValue = @{
            isEnabled = [bool]$UserGroupSettingsEnabled
        }
    }

    if ($UserGroupSettingsEnabled -eq $true) {
        $userGroupSetting.usergroupDetails = $groupDetails
    }

    $aiFeatures.usergroupSettings = @($userGroupSetting)
}

# Request body for POST /api/data/settings/tenant. The tenant is taken from the
# signed-in token, so only the AIFeatures value is sent.
$body = @{
    settings = @{
        AIFeatures = $aiFeatures
    }
} | ConvertTo-Json -Depth 6

Write-Host "POST $endpoint" -ForegroundColor Cyan
Write-Host "  AIFeatures.isEnabled = $IsEnabled"
if ($null -ne $UserGroupSettingsEnabled) {
    Write-Host "  AIFeatures.usergroupSettings[0].settingValue.isEnabled = $UserGroupSettingsEnabled"
    if ($UserGroupSettingsEnabled -eq $true) {
        Write-Host "  AIFeatures.usergroupSettings[0].usergroupDetails count = $($UserGroupDetails.Count)"
    }
}
Write-Host "Body:" -ForegroundColor DarkGray
Write-Host $body -ForegroundColor DarkGray

$requestParams = @{
    Uri = $endpoint
    Method = 'Post'
    Headers = @{ Authorization = "Bearer $token" }
    ContentType = 'application/json'
    Body = $body
}
if ((Get-Command Invoke-WebRequest).Parameters.ContainsKey('UseBasicParsing')) {
    $requestParams.UseBasicParsing = $true
}

$response = Invoke-WebRequest @requestParams

Write-Host "`nStatus: $($response.StatusCode) $($response.StatusDescription)" -ForegroundColor Green
if ($response.Content) {
    Write-Host $response.Content
}
