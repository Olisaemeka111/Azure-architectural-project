# Create Azure Storage Account for Laptop Backup
# This script creates a storage account and container for backing up Desktop, Downloads, and Documents

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Azure Backup Storage Setup" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Configuration
$resourceGroupName = "laptop-backup-rg"
$storageAccountName = "laptopbackup$(Get-Random -Minimum 1000 -Maximum 9999)"
$location = "East US"
$containerName = "laptop-backup"

# Check Azure login
Write-Host "Checking Azure authentication..." -ForegroundColor Cyan
$account = az account show 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Not logged in to Azure. Please run 'az login'" -ForegroundColor Red
    exit 1
}
Write-Host "[OK] Authenticated to Azure" -ForegroundColor Green
Write-Host ""

# Create Resource Group
Write-Host "Creating resource group: $resourceGroupName..." -ForegroundColor Cyan
$result = az group create --name $resourceGroupName --location $location 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] Resource group created" -ForegroundColor Green
} else {
    Write-Host "Resource group may already exist, continuing..." -ForegroundColor Yellow
}
Write-Host ""

# Create Storage Account
Write-Host "Creating storage account: $storageAccountName..." -ForegroundColor Cyan
$result = az storage account create --resource-group $resourceGroupName --name $storageAccountName --location $location --sku Standard_LRS --kind StorageV2 --access-tier Hot --https-only true 2>&1

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to create storage account" -ForegroundColor Red
    exit 1
}
Write-Host "[OK] Storage account created" -ForegroundColor Green
Write-Host ""

# Wait for storage account to be ready
Write-Host "Waiting for storage account to be ready..." -ForegroundColor Cyan
Start-Sleep -Seconds 10

# Create Container
Write-Host "Creating container: $containerName..." -ForegroundColor Cyan
$storageKey = az storage account keys list --resource-group $resourceGroupName --account-name $storageAccountName --query "[0].value" -o tsv
$result = az storage container create --name $containerName --account-name $storageAccountName --account-key $storageKey --public-access off 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] Container created" -ForegroundColor Green
} else {
    Write-Host "Container may already exist, continuing..." -ForegroundColor Yellow
}
Write-Host ""

# Get Storage Account Connection String
$connectionString = az storage account show-connection-string --resource-group $resourceGroupName --name $storageAccountName --query "connectionString" -o tsv

# Save configuration to file
$config = @{
    ResourceGroupName = $resourceGroupName
    StorageAccountName = $storageAccountName
    ContainerName = $containerName
    Location = $location
    ConnectionString = $connectionString
    StorageKey = $storageKey
} | ConvertTo-Json

$config | Out-File -FilePath "backup-storage-config.json" -Encoding UTF8

Write-Host "======================================" -ForegroundColor Green
Write-Host "Storage Account Created Successfully!" -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Green
Write-Host ""
Write-Host "Resource Group: $resourceGroupName" -ForegroundColor White
Write-Host "Storage Account: $storageAccountName" -ForegroundColor White
Write-Host "Container: $containerName" -ForegroundColor White
Write-Host "Location: $location" -ForegroundColor White
Write-Host ""
Write-Host "Configuration saved to: backup-storage-config.json" -ForegroundColor Yellow
Write-Host ""
Write-Host "Next step: Run 'backup-laptop.ps1' to start backing up your folders" -ForegroundColor Cyan
Write-Host ""
