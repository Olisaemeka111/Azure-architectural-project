# Fix: Bastion Not Allowing Commands

## Quick Fix Steps

### Step 1: Open PowerShell (Not CMD)

In the Bastion session:
1. Press `Win + X`
2. Select **"Windows PowerShell (Admin)"**
3. Click **Yes** when prompted

### Step 2: Fix Execution Policy

Copy and paste this into PowerShell:

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process -Force
Get-ExecutionPolicy
```

Should show: `RemoteSigned`

### Step 3: Test Basic Commands

```powershell
Get-Command Install-WindowsFeature
```

If this works, you're ready to proceed.

---

## If Still Not Working

### Option A: Use Command Prompt First

1. Press `Win + R`
2. Type: `cmd`
3. Press `Ctrl + Shift + Enter` (opens as admin)
4. Type: `powershell`
5. Press Enter

### Option B: Run Commands Directly

In CMD (as admin), run:

```cmd
powershell -ExecutionPolicy Bypass -Command "Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools"
```

### Option C: Use PowerShell ISE

1. Press `Win + R`
2. Type: `powershell_ise`
3. Press Enter
4. Run commands in the bottom pane

---

## Common Issues & Fixes

### Issue: "Execution Policy" Error

**Fix:**
```powershell
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
```

### Issue: "Access Denied"

**Fix:** Make sure you're running as Administrator:
- Right-click PowerShell → Run as Administrator

### Issue: "Command Not Recognized"

**Fix:** You might be in PowerShell Core. Use Windows PowerShell:
- Press `Win + X` → Select "Windows PowerShell" (not Terminal)

---

## Verify Everything Works

Run this test script:

```powershell
# Test 1: Check user
Write-Host "User: $env:USERNAME" -ForegroundColor Cyan

# Test 2: Check admin rights
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Write-Host "Is Admin: $isAdmin" -ForegroundColor $(if($isAdmin){"Green"}else{"Red"})

# Test 3: Check execution policy
Write-Host "Execution Policy: $(Get-ExecutionPolicy)" -ForegroundColor Cyan

# Test 4: Check if AD module is available
$adModule = Get-Module -ListAvailable -Name ADDSDeployment
if ($adModule) {
    Write-Host "AD Module: Available" -ForegroundColor Green
} else {
    Write-Host "AD Module: Will be installed with AD-DS feature" -ForegroundColor Yellow
}
```

---

## Install AD - Complete Command

Once PowerShell is working, run this complete block:

```powershell
# Set execution policy
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope Process -Force

# Install AD DS
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

# Install DNS
Install-WindowsFeature -Name DNS -IncludeManagementTools

# Configure Domain Controller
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

## Still Not Working?

1. **Screenshot the error** - What exact message do you see?
2. **Check what window you're in:**
   - Is it CMD or PowerShell?
   - Is it running as admin?
3. **Try typing this first:**
   ```cmd
   powershell
   ```
   Then press Enter (this switches CMD to PowerShell)

