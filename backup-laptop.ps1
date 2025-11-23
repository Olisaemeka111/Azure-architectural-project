# Laptop Backup Script - Backs up Desktop, Downloads, and Documents to Azure Storage
# Uses AzCopy for efficient file synchronization

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Laptop Backup to Azure Storage" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Check if AzCopy is installed
Write-Host "Checking for AzCopy..." -ForegroundColor Cyan
$azCopyPath = Get-Command azcopy -ErrorAction SilentlyContinue
if (-not $azCopyPath) {
    Write-Host "AzCopy not found. Installing..." -ForegroundColor Yellow
    Write-Host "Downloading AzCopy..." -ForegroundColor Cyan
    
    # Download AzCopy
    $azCopyUrl = "https://aka.ms/downloadazcopy-v10-windows"
    $azCopyZip = "$env:TEMP\azcopy.zip"
    $azCopyDir = "$env:TEMP\azcopy"
    
    try {
        Invoke-WebRequest -Uri $azCopyUrl -OutFile $azCopyZip -UseBasicParsing
        Expand-Archive -Path $azCopyZip -DestinationPath $azCopyDir -Force
        $azCopyExe = Get-ChildItem -Path $azCopyDir -Recurse -Filter "azcopy.exe" | Select-Object -First 1
        $azCopyPath = $azCopyExe.FullName
        Write-Host "[OK] AzCopy downloaded" -ForegroundColor Green
    } catch {
        Write-Host "ERROR: Failed to download AzCopy. Please download manually from: https://aka.ms/downloadazcopy-v10-windows" -ForegroundColor Red
        exit 1
    }
} else {
    $azCopyPath = $azCopyPath.Source
    Write-Host "[OK] AzCopy found at: $azCopyPath" -ForegroundColor Green
}
Write-Host ""

# Load configuration
if (-not (Test-Path "backup-storage-config.json")) {
    Write-Host "ERROR: backup-storage-config.json not found." -ForegroundColor Red
    Write-Host "Please run 'create-backup-storage.ps1' first to create the storage account." -ForegroundColor Yellow
    exit 1
}

$config = Get-Content "backup-storage-config.json" | ConvertFrom-Json
$storageAccountName = $config.StorageAccountName
$containerName = $config.ContainerName
$storageKey = $config.StorageKey
$connectionString = $config.ConnectionString

Write-Host "Using Storage Account: $storageAccountName" -ForegroundColor White
Write-Host "Container: $containerName" -ForegroundColor White
Write-Host ""

# Define folders to backup
$userProfile = $env:USERPROFILE
$foldersToBackup = @(
    @{
        Name = "Desktop"
        Path = Join-Path $userProfile "Desktop"
        ContainerPath = "Desktop"
    },
    @{
        Name = "Downloads"
        Path = Join-Path $userProfile "Downloads"
        ContainerPath = "Downloads"
    },
    @{
        Name = "Documents"
        Path = Join-Path $userProfile "Documents"
        ContainerPath = "Documents"
    }
)

# Check if folders exist
Write-Host "Checking folders to backup..." -ForegroundColor Cyan
foreach ($folder in $foldersToBackup) {
    if (Test-Path $folder.Path) {
        $size = (Get-ChildItem -Path $folder.Path -Recurse -ErrorAction SilentlyContinue | 
                 Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
        $sizeGB = [math]::Round($size / 1GB, 2)
        Write-Host "  [OK] $($folder.Name): $sizeGB GB" -ForegroundColor Green
    } else {
        Write-Host "  [SKIP] $($folder.Name): Not found" -ForegroundColor Red
    }
}
Write-Host ""

# Use connection string method for reliable authentication
Write-Host "Configuring backup..." -ForegroundColor Cyan
$storageUrl = "https://$storageAccountName.blob.core.windows.net/$containerName"
Write-Host "[OK] Storage configured" -ForegroundColor Green
Write-Host ""

# Backup each folder
$backupLog = @()
$totalFiles = 0
$totalSize = 0

foreach ($folder in $foldersToBackup) {
    if (-not (Test-Path $folder.Path)) {
        Write-Host "Skipping $($folder.Name) - folder not found" -ForegroundColor Yellow
        continue
    }

    Write-Host "======================================" -ForegroundColor Cyan
    Write-Host "Backing up: $($folder.Name)" -ForegroundColor Cyan
    Write-Host "Source: $($folder.Path)" -ForegroundColor White
    Write-Host "Destination: $containerName/$($folder.ContainerPath)" -ForegroundColor White
    Write-Host ""

    $startTime = Get-Date
    $destinationUrl = "$storageUrl/$($folder.ContainerPath)/"

    # Generate SAS token for this specific operation
    Write-Host "Starting backup..." -ForegroundColor Cyan
    $sasExpiry = (Get-Date).AddHours(1).ToString("yyyy-MM-ddTHH:mm:ssZ")
    $sasToken = az storage container generate-sas --name $containerName --account-name $storageAccountName --account-key $storageKey --permissions "rwdl" --expiry $sasExpiry --output tsv 2>&1
    $sasToken = $sasToken.Trim()
    
    # Build destination URL with SAS token
    $destinationUrl = "https://$storageAccountName.blob.core.windows.net/$containerName/$($folder.ContainerPath)/?$sasToken"
    & $azCopyPath copy $folder.Path $destinationUrl --recursive 2>&1 | Tee-Object -Variable output

    $endTime = Get-Date
    $duration = $endTime - $startTime

    # Count files
    $fileCount = (Get-ChildItem -Path $folder.Path -Recurse -File -ErrorAction SilentlyContinue).Count
    $folderSize = (Get-ChildItem -Path $folder.Path -Recurse -ErrorAction SilentlyContinue | 
                   Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum

    $totalFiles += $fileCount
    $totalSize += $folderSize

    $backupLog += [PSCustomObject]@{
        Folder = $folder.Name
        Files = $fileCount
        SizeGB = [math]::Round($folderSize / 1GB, 2)
        Duration = "$($duration.Minutes)m $($duration.Seconds)s"
        Status = if ($LASTEXITCODE -eq 0) { "Success" } else { "Failed" }
    }

    if ($LASTEXITCODE -eq 0) {
        Write-Host "[OK] $($folder.Name) backup completed in $($duration.Minutes)m $($duration.Seconds)s" -ForegroundColor Green
    } else {
        Write-Host "[ERROR] $($folder.Name) backup failed" -ForegroundColor Red
    }
    Write-Host ""
}

# Summary
Write-Host "======================================" -ForegroundColor Green
Write-Host "Backup Summary" -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Green
Write-Host ""
$backupLog | Format-Table -AutoSize
Write-Host ""
Write-Host "Total Files: $totalFiles" -ForegroundColor White
Write-Host "Total Size: $([math]::Round($totalSize / 1GB, 2)) GB" -ForegroundColor White
Write-Host ""
Write-Host "Storage Account: $storageAccountName" -ForegroundColor White
Write-Host "Container: $containerName" -ForegroundColor White
Write-Host ""
Write-Host "To run incremental backups, simply run this script again." -ForegroundColor Cyan
Write-Host "AzCopy will only upload new or changed files." -ForegroundColor Cyan
Write-Host ""

# Save backup log
$backupLog | ConvertTo-Json | Out-File -FilePath "backup-log.json" -Encoding UTF8
Write-Host "Backup log saved to: backup-log.json" -ForegroundColor Yellow
Write-Host ""
