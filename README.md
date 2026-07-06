# Set Tenant AI Features for Copilot for Sales

This package contains a PowerShell script that configures tenant-wide
**AI Features** settings for Microsoft Copilot for Sales. It signs you in interactively
and calls the Copilot for Sales settings API on your behalf.

## Contents

| File | Purpose |
|------|---------|
| `Get-TenantAiFeatures.ps1` | Reads current AI Features settings for your tenant. |
| `Set-TenantAiFeatures.ps1` | Main script. Enables or disables AI Features and optional user group settings for your tenant. |
| `Get-SpUserToken.ps1` | Helper script. Acquires the user sign-in token used by the main script. |

> Keep all files in the same folder. `Set-TenantAiFeatures.ps1` and `Get-TenantAiFeatures.ps1` call `Get-SpUserToken.ps1`
> from the folder it lives in.

## Prerequisites

- **Windows PowerShell 5.1** or **PowerShell 7+**.
- Internet access to sign in with your Microsoft account.
- An account that is an administrator for the tenant whose setting you want to change.
- On first run, the script automatically installs the `MSAL.PS` PowerShell module for the
  current user (no administrator rights required).

## Quick start

1. Open PowerShell and change to the folder that contains the scripts.
2. Run one of the commands below. A browser window opens for you to sign in.

```powershell
# Read current AI Features settings
.\Get-TenantAiFeatures.ps1

# Enable AI Features for your tenant
.\Set-TenantAiFeatures.ps1 -IsEnabled $true

# Disable AI Features for your tenant
.\Set-TenantAiFeatures.ps1 -IsEnabled $false
```

On success you will see a `Status: 200 OK` line.

## Read current settings

Use the read script to get the current tenant settings:

```powershell
.\Get-TenantAiFeatures.ps1
```

For a specific tenant or region:

```powershell
.\Get-TenantAiFeatures.ps1 -TenantId <your-tenant-id> -BaseUrl 'https://<your-region>.vivasales.dynamics.com'
```

## Parameters

| Parameter | Required | Default | Description |
|-----------|----------|---------|-------------|
| `-IsEnabled` | Yes | — | `$true` to enable AI Features, `$false` to disable. |
| `-UserGroupSettingsEnabled` | No | Not sent | `$true` to enable `usergroupSettings`, `$false` to disable it. When set to `$true`, you must also pass `-UserGroupDetails`. |
| `-UserGroupDetails` | No | Not sent | Array of objects with `id` and `name` for each security group. The `id` value is the Microsoft Entra object id of the security group. Used only when `-UserGroupSettingsEnabled $true`. |
| `-BaseUrl` | No | `https://nam.vivasales.dynamics.com` | The regional Copilot for Sales service endpoint. **See "Regional endpoint" below.** |
| `-TenantId` | No | `organizations` | The Microsoft Entra (Azure AD) tenant to sign in to. Leave the default to sign in with the account you choose, or pass a specific tenant id. |

## User group settings

To send the `usergroupSettings` payload, pass `-UserGroupSettingsEnabled` and, when it is
`$true`, also pass `-UserGroupDetails`.

For each item in `-UserGroupDetails`:
- `id` = the Microsoft Entra object id of the security group
- `name` = the display name of the security group

### Examples

Enable AI Features without configuring user group settings:

```powershell
.\Set-TenantAiFeatures.ps1 -IsEnabled $true
```

Disable AI Features without configuring user group settings:

```powershell
.\Set-TenantAiFeatures.ps1 -IsEnabled $false
```

```powershell
$groups = @(
    @{ id = '75af1ca3-66db-4227-8bc4-b81239f3e240'; name = 'AgentTechgroup' },
    @{ id = '918a06ef-5e8e-4f05-9bc3-a39a9c941afe'; name = 'ftbootcamp-ecommerceadmins' }
)

# Enable AI Features and enable user group settings
.\Set-TenantAiFeatures.ps1 -IsEnabled $true -UserGroupSettingsEnabled $true -UserGroupDetails $groups

# Enable AI Features and disable user group settings
.\Set-TenantAiFeatures.ps1 -IsEnabled $true -UserGroupSettingsEnabled $false

# Disable AI Features and disable user group settings
.\Set-TenantAiFeatures.ps1 -IsEnabled $false -UserGroupSettingsEnabled $false
```

You can combine the new parameters with `-TenantId` or `-BaseUrl` as needed:

```powershell
.\Set-TenantAiFeatures.ps1 -TenantId <your-tenant-id> -IsEnabled $true -UserGroupSettingsEnabled $true -UserGroupDetails $groups

.\Set-TenantAiFeatures.ps1 -BaseUrl 'https://<your-region>.vivasales.dynamics.com' -IsEnabled $true -UserGroupSettingsEnabled $true -UserGroupDetails $groups
```

### Payload examples

Parameter combinations for the payload examples above:

- `-IsEnabled $true` -> Enable AI Features without user group settings
- `-IsEnabled $false` -> Disable AI Features without user group settings
- `-IsEnabled $true -UserGroupSettingsEnabled $true -UserGroupDetails $groups` -> Enable AI Features with user group settings enabled
- `-IsEnabled $true -UserGroupSettingsEnabled $false` -> Enable AI Features with user group settings disabled
- `-IsEnabled $false -UserGroupSettingsEnabled $false` -> Disable AI Features with user group settings disabled

Enable AI Features without user group settings:

```powershell
.\Set-TenantAiFeatures.ps1 -IsEnabled $true
```

```json
{
  "settings": {
    "AIFeatures": {
      "settingValue": {
        "isEnabled": true
      }
    }
  }
}
```

Disable AI Features without user group settings:

```powershell
.\Set-TenantAiFeatures.ps1 -IsEnabled $false
```

```json
{
  "settings": {
    "AIFeatures": {
      "settingValue": {
        "isEnabled": false
      }
    }
  }
}
```

Enable AI Features with user group settings enabled:

```powershell
$groups = @(
    @{ id = '75af1ca3-66db-4227-8bc4-b81239f3e240'; name = 'AgentTechgroup' },
    @{ id = '918a06ef-5e8e-4f05-9bc3-a39a9c941afe'; name = 'ftbootcamp-ecommerceadmins' }
)

.\Set-TenantAiFeatures.ps1 -IsEnabled $true -UserGroupSettingsEnabled $true -UserGroupDetails $groups
```

```json
{
  "settings": {
    "AIFeatures": {
      "settingValue": {
        "isEnabled": true
      },
      "usergroupSettings": [
        {
          "settingValue": {
            "isEnabled": true
          },
          "usergroupDetails": [
            {
              "id": "75af1ca3-66db-4227-8bc4-b81239f3e240",
              "name": "AgentTechgroup"
            },
            {
              "id": "918a06ef-5e8e-4f05-9bc3-a39a9c941afe",
              "name": "ftbootcamp-ecommerceadmins"
            }
          ]
        }
      ]
    }
  }
}
```

Enable AI Features with user group settings disabled:

```powershell
.\Set-TenantAiFeatures.ps1 -IsEnabled $true -UserGroupSettingsEnabled $false
```

```json
{
  "settings": {
    "AIFeatures": {
      "settingValue": {
        "isEnabled": true
      },
      "usergroupSettings": [
        {
          "settingValue": {
            "isEnabled": false
          }
        }
      ]
    }
  }
}
```

Disable AI Features with user group settings disabled:

```powershell
.\Set-TenantAiFeatures.ps1 -IsEnabled $false -UserGroupSettingsEnabled $false
```

```json
{
  "settings": {
    "AIFeatures": {
      "settingValue": {
        "isEnabled": false
      },
      "usergroupSettings": [
        {
          "settingValue": {
            "isEnabled": false
          }
        }
      ]
    }
  }
}
```

## Regional endpoint

The script defaults to the **North America (NAM)** endpoint:
`https://nam.vivasales.dynamics.com`.

The region to use in `-BaseUrl` is the **home geo of the tenant**.

If your organization is hosted in a different region, pass your region's endpoint with
`-BaseUrl`. For example:

```powershell
.\Set-TenantAiFeatures.ps1 -BaseUrl 'https://<your-region>.vivasales.dynamics.com' -IsEnabled $true
```

How to find the region:

1. Determine the tenant's **home geo**.
2. Use that home geo value as the region in `https://<region>.vivasales.dynamics.com`.

This information can be found by your Microsoft 365 tenant administrator. If needed, you
can also check with your Microsoft representative before running the script.

## Targeting a specific tenant

By default, sign-in uses `organizations`, which lets you choose an account at the sign-in
prompt and targets that account's tenant. If you have access to multiple tenants and want
to be explicit, pass the tenant id:

```powershell
.\Set-TenantAiFeatures.ps1 -TenantId <your-tenant-id> -IsEnabled $true
```

## Sign-in notes

- The first run opens a browser for sign-in and caches the token, so later runs usually do
  not prompt again until the token expires.
- If the sign-in prompt does not appear, or you need to switch accounts, you can clear the
  cached sign-in:

  ```powershell
  Import-Module MSAL.PS
  Clear-MsalTokenCache
  ```

## Troubleshooting

| Symptom | What to do |
|---------|------------|
| `Status` is not `200` | Confirm your account is a tenant administrator and that `-BaseUrl` matches your region. |
| Sign-in resolves to the wrong tenant | Pass `-TenantId <your-tenant-id>` explicitly. |
| Script cannot install `MSAL.PS` | Ensure you have internet access and that PowerShell can reach the PowerShell Gallery. |
| Execution policy blocks the script | Run PowerShell as the current user with `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass` for the session, then rerun. |
