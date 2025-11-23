# Azure Multi-Region HA - Production Environment Deployment Script

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Azure Multi-Region HA Deployment" -ForegroundColor Cyan
Write-Host "Environment: PRODUCTION" -ForegroundColor Red
Write-Host "======================================`n" -ForegroundColor Cyan

# Set Terraform path
$TF_PATH = "$env:LOCALAPPDATA\Programs\Terraform\terraform.exe"

# Verify Terraform is installed
if (!(Test-Path $TF_PATH)) {
    Write-Host "ERROR: Terraform not found at $TF_PATH" -ForegroundColor Red
    Write-Host "Please install Terraform first." -ForegroundColor Red
    exit 1
}

Write-Host "✓ Terraform found" -ForegroundColor Green

# Set credentials from Azure Key Vault (RECOMMENDED!)
Write-Host "`nSetting environment variables..." -ForegroundColor Cyan
Write-Host "⚠ WARNING: Production deployment requires secure credential management!" -ForegroundColor Yellow
Write-Host "Using Azure Key Vault is strongly recommended.`n" -ForegroundColor Yellow

# Option 1: From Key Vault (recommended)
Write-Host "Attempting to retrieve credentials from Azure Key Vault..." -ForegroundColor Cyan
$vaultName = Read-Host "Enter Key Vault name (or press Enter to skip)"

if ($vaultName) {
    try {
        $env:TF_VAR_admin_password = az keyvault secret show --name admin-password --vault-name $vaultName --query value -o tsv
        $env:TF_VAR_sql_admin_password = az keyvault secret show --name sql-password --vault-name $vaultName --query value -o tsv
        Write-Host "✓ Credentials retrieved from Key Vault" -ForegroundColor Green
    } catch {
        Write-Host "ERROR: Failed to retrieve credentials from Key Vault" -ForegroundColor Red
        exit 1
    }
} else {
    # Option 2: Manual entry (not recommended for production!)
    Write-Host "`nManual credential entry (NOT RECOMMENDED FOR PRODUCTION)" -ForegroundColor Yellow
    $secureAdminPass = Read-Host "Enter admin password" -AsSecureString
    $secureSQLPass = Read-Host "Enter SQL admin password" -AsSecureString
    $env:TF_VAR_admin_password = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureAdminPass))
    $env:TF_VAR_sql_admin_password = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureSQLPass))
    Write-Host "✓ Credentials set" -ForegroundColor Green
}

# Check Azure login
Write-Host "`nChecking Azure authentication..." -ForegroundColor Cyan
try {
    $account = az account show 2>$null | ConvertFrom-Json
    Write-Host "✓ Logged into Azure as: $($account.user.name)" -ForegroundColor Green
    Write-Host "  Subscription: $($account.name)" -ForegroundColor Yellow
} catch {
    Write-Host "ERROR: Not logged into Azure" -ForegroundColor Red
    Write-Host "Please run 'az login' first" -ForegroundColor Red
    exit 1
}

# Terraform Plan
Write-Host "`n======================================" -ForegroundColor Cyan
Write-Host "Creating Terraform Plan..." -ForegroundColor Cyan
Write-Host "======================================`n" -ForegroundColor Cyan

& $TF_PATH plan -var-file=terraform.tfvars.prod -out=prod.tfplan

if ($LASTEXITCODE -ne 0) {
    Write-Host "`nERROR: Terraform plan failed!" -ForegroundColor Red
    exit 1
}

# Confirm deployment
Write-Host "`n======================================" -ForegroundColor Red
Write-Host "⚠ PRODUCTION DEPLOYMENT WARNING ⚠" -ForegroundColor Red
Write-Host "======================================" -ForegroundColor Red
Write-Host "`nThis will create approximately 80-90 Azure resources."
Write-Host "Estimated monthly cost: ~$3,800-4,500" -ForegroundColor Yellow
Write-Host "Deployment time: ~45-60 minutes" -ForegroundColor Yellow
Write-Host "`nThis is a PRODUCTION deployment and will affect live systems!`n" -ForegroundColor Red

$confirm1 = Read-Host "Type 'PRODUCTION' to confirm this is intentional"
if ($confirm1 -ne "PRODUCTION") {
    Write-Host "`nDeployment cancelled." -ForegroundColor Yellow
    exit 0
}

$confirm2 = Read-Host "Type 'yes' to proceed with deployment"
if ($confirm2 -ne "yes") {
    Write-Host "`nDeployment cancelled." -ForegroundColor Yellow
    exit 0
}

# Deploy
Write-Host "`n======================================" -ForegroundColor Cyan
Write-Host "Deploying Infrastructure..." -ForegroundColor Cyan
Write-Host "======================================`n" -ForegroundColor Cyan

& $TF_PATH apply prod.tfplan

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n======================================" -ForegroundColor Green
    Write-Host "✓ Production Deployment Successful!" -ForegroundColor Green
    Write-Host "======================================`n" -ForegroundColor Green
    
    Write-Host "Saving outputs..." -ForegroundColor Cyan
    & $TF_PATH output | Out-File -FilePath "prod-outputs.txt"
    Write-Host "✓ Outputs saved to prod-outputs.txt`n" -ForegroundColor Green
    
    Write-Host "CRITICAL NEXT STEPS:" -ForegroundColor Red
    Write-Host "1. Verify all resources deployed successfully in Azure Portal"
    Write-Host "2. Configure Active Directory domain controllers"
    Write-Host "3. Set up SQL Always On availability groups"
    Write-Host "4. Enable Azure Backup for all VMs"
    Write-Host "5. Configure monitoring and alerts"
    Write-Host "6. Test disaster recovery procedures"
    Write-Host "7. Deploy your applications"
    Write-Host "`nSee DEPLOYMENT_GUIDE.md for detailed instructions.`n"
    
    Write-Host "Monitor the deployment for the next 24 hours!" -ForegroundColor Yellow
} else {
    Write-Host "`nERROR: Production deployment failed!" -ForegroundColor Red
    Write-Host "Check the errors above and contact support if needed." -ForegroundColor Red
    exit 1
}

