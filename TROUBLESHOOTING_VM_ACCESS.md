# Troubleshooting VM Access Issues

## Issue: Can't Run Commands After Logging In

### Solution 1: Open PowerShell as Administrator

1. **Right-click** on the Start button (or press `Win + X`)
2. Select **"Windows PowerShell (Admin)"** or **"Terminal (Admin)"**
3. If prompted, click **"Yes"** to allow changes

### Solution 2: Check Execution Policy

If you're in PowerShell but commands are blocked, run:

```powershell
# Check current execution policy
Get-ExecutionPolicy

# If it's Restricted, change it temporarily
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process -Force

# Verify it changed
Get-ExecutionPolicy
```

### Solution 3: Verify You're in PowerShell (Not CMD)

- **PowerShell prompt looks like:** `PS C:\Users\azureadmin>`
- **CMD prompt looks like:** `C:\Users\azureadmin>`

If you're in CMD, type `powershell` and press Enter to switch.

### Solution 4: Run Commands Directly

If you're having issues, try running commands one at a time:

```powershell
# Test if PowerShell is working
Get-Command Install-WindowsFeature

# If that works, proceed with AD installation
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
```

### Solution 5: Check User Permissions

Verify you're logged in as the administrator:

```powershell
# Check current user
whoami

# Should show: COMPUTERNAME\azureadmin

# Check if you're in Administrators group
net localgroup Administrators
```

### Solution 6: Use Run as Administrator

1. Press `Win + R`
2. Type: `powershell`
3. Press `Ctrl + Shift + Enter` (opens as admin)
4. Click "Yes" when prompted

---

## Quick Fix Script

Copy and paste this entire block into PowerShell:

```powershell
# Verify PowerShell access
Write-Host "Current User: $env:USERNAME" -ForegroundColor Cyan
Write-Host "Execution Policy: $(Get-ExecutionPolicy)" -ForegroundColor Cyan

# Set execution policy for current session
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process -Force

# Verify admin access
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Write-Host "Is Administrator: $isAdmin" -ForegroundColor $(if($isAdmin){"Green"}else{"Red"})

# If not admin, you'll need to open PowerShell as Administrator
if (-not $isAdmin) {
    Write-Host "`nWARNING: You need Administrator privileges!" -ForegroundColor Red
    Write-Host "Right-click Start → Windows PowerShell (Admin)" -ForegroundColor Yellow
}
```

---

## Common Error Messages and Fixes

### Error: "Install-WindowsFeature : The term 'Install-WindowsFeature' is not recognized"

**Fix:** You're in PowerShell Core (PowerShell 7+). Use:
```powershell
# Switch to Windows PowerShell
pwsh -Command "& {Import-Module ServerManager; Install-WindowsFeature -Name AD-Domain-Services}"
```

Or open **Windows PowerShell** (not PowerShell 7):
- Press `Win + X`
- Select **"Windows PowerShell"** (not "Terminal")

### Error: "Execution Policy" errors

**Fix:**
```powershell
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
```

### Error: "Access Denied" or "Insufficient Privileges"

**Fix:** You need to run PowerShell as Administrator (see Solution 1 above)

---

## Step-by-Step: First Domain Controller Setup

Once you have PowerShell running as Administrator:

```powershell
# Step 1: Install AD DS
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

# Step 2: Install DNS
Install-WindowsFeature -Name DNS -IncludeManagementTools

# Step 3: Configure Domain Controller
$SafeModePassword = ConvertTo-SecureString "DevDSRMP@ssw0rd123!" -AsPlainText -Force

Install-ADDSForest `
    -DomainName "dev.contoso.local" `
    -DomainNetbiosName "DEV" `
    -ForestMode "Win2012R2" `
    -DomainMode "Win2012R2" `
    -SafeModeAdministratorPassword $SafeModePassword `
    -InstallDns `
    -Force
```

---

## Still Having Issues?

1. **Screenshot the error message** - This helps identify the exact issue
2. **Check what window you're in:**
   - Azure Bastion web interface?
   - RDP session?
   - PowerShell ISE?
3. **Try Command Prompt as alternative:**
   ```cmd
   powershell -Command "Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools"
   ```

