# Azure Multi-Region HA - Staging Environment Deployment Script

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Azure Multi-Region HA Deployment" -ForegroundColor Cyan
Write-Host "Environment: STAGING" -ForegroundColor Yellow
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

# Set credentials (CHANGE THESE!)
Write-Host "`nSetting environment variables..." -ForegroundColor Cyan
$env:TF_VAR_admin_password = "StagingP@ssw0rd123!Complex"
$env:TF_VAR_sql_admin_password = "SQLStagingP@ssw0rd123!"
Write-Host "✓ Credentials set" -ForegroundColor Green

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

& $TF_PATH plan -var-file=terraform.tfvars.staging -out=staging.tfplan

if ($LASTEXITCODE -ne 0) {
    Write-Host "`nERROR: Terraform plan failed!" -ForegroundColor Red
    exit 1
}

# Confirm deployment
Write-Host "`n======================================" -ForegroundColor Cyan
Write-Host "Ready to Deploy!" -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "`nThis will create approximately 80-90 Azure resources."
Write-Host "Estimated monthly cost: ~$2,000-2,500" -ForegroundColor Yellow
Write-Host "Deployment time: ~45-60 minutes`n" -ForegroundColor Yellow

$confirm = Read-Host "Do you want to proceed with deployment? (yes/no)"

if ($confirm -ne "yes") {
    Write-Host "`nDeployment cancelled." -ForegroundColor Yellow
    exit 0
}

# Deploy
Write-Host "`n======================================" -ForegroundColor Cyan
Write-Host "Deploying Infrastructure..." -ForegroundColor Cyan
Write-Host "======================================`n" -ForegroundColor Cyan

& $TF_PATH apply staging.tfplan

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n======================================" -ForegroundColor Green
    Write-Host "✓ Deployment Successful!" -ForegroundColor Green
    Write-Host "======================================`n" -ForegroundColor Green
    
    Write-Host "Saving outputs..." -ForegroundColor Cyan
    & $TF_PATH output | Out-File -FilePath "staging-outputs.txt"
    Write-Host "✓ Outputs saved to staging-outputs.txt`n" -ForegroundColor Green
    
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "1. Configure Active Directory domain controllers"
    Write-Host "2. Set up SQL Always On availability groups"
    Write-Host "3. Deploy your applications"
    Write-Host "`nSee DEPLOYMENT_GUIDE.md for detailed instructions.`n"
} else {
    Write-Host "`nERROR: Deployment failed!" -ForegroundColor Red
    exit 1
}

