# Laptop Restore Script - Restores Desktop, Downloads, and Documents from Azure Storage
# Uses AzCopy for efficient file download

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("Desktop", "Downloads", "Documents", "All")]
    [string]$Folder = "All",
    
    [Parameter(Mandatory=$false)]
    [switch]$Overwrite,
    
    [Parameter(Mandatory=$false)]
    [string]$RestorePath = ""
)

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Laptop Restore from Azure Storage" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Check if AzCopy is installed
Write-Host "Checking for AzCopy..." -ForegroundColor Cyan
$azCopyPath = Get-Command azcopy -ErrorAction SilentlyContinue
if (-not $azCopyPath) {
    Write-Host "AzCopy not found. Checking for local installation..." -ForegroundColor Yellow
    
    # Check common AzCopy locations
    $azCopyLocations = @(
        "$env:USERPROFILE\AppData\Local\Microsoft\Azure Storage Explorer\azcopy",
        "$env:TEMP\azcopy",
        "$env:ProgramFiles\Microsoft SDKs\Azure\AzCopy"
    )
    
    $azCopyExe = $null
    foreach ($location in $azCopyLocations) {
        $exe = Get-ChildItem -Path $location -Recurse -Filter "azcopy.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($exe) {
            $azCopyExe = $exe.FullName
            break
        }
    }
    
    if (-not $azCopyExe) {
        Write-Host "ERROR: AzCopy not found. Please install AzCopy first." -ForegroundColor Red
        Write-Host "Download from: https://aka.ms/downloadazcopy-v10-windows" -ForegroundColor Yellow
        Write-Host "Or run backup-laptop.ps1 first to auto-download it." -ForegroundColor Yellow
        exit 1
    }
    
    $azCopyPath = $azCopyExe
    Write-Host "[OK] AzCopy found at: $azCopyPath" -ForegroundColor Green
} else {
    $azCopyPath = $azCopyPath.Source
    Write-Host "[OK] AzCopy found at: $azCopyPath" -ForegroundColor Green
}
Write-Host ""

# Load configuration
if (-not (Test-Path "backup-storage-config.json")) {
    Write-Host "ERROR: backup-storage-config.json not found." -ForegroundColor Red
    Write-Host "Please ensure you have run the backup process first." -ForegroundColor Yellow
    exit 1
}

$config = Get-Content "backup-storage-config.json" | ConvertFrom-Json
$storageAccountName = $config.StorageAccountName
$containerName = $config.ContainerName
$storageKey = $config.StorageKey

Write-Host "Using Storage Account: $storageAccountName" -ForegroundColor White
Write-Host "Container: $containerName" -ForegroundColor White
Write-Host ""

# Define folders to restore
$userProfile = $env:USERPROFILE
$foldersToRestore = @{
    "Desktop" = @{
        LocalPath = Join-Path $userProfile "Desktop"
        ContainerPath = "Desktop"
    }
    "Downloads" = @{
        LocalPath = Join-Path $userProfile "Downloads"
        ContainerPath = "Downloads"
    }
    "Documents" = @{
        LocalPath = Join-Path $userProfile "Documents"
        ContainerPath = "Documents"
    }
}

# Determine which folders to restore
$foldersToProcess = @()
if ($Folder -eq "All") {
    $foldersToProcess = $foldersToRestore.Keys
} else {
    if ($foldersToRestore.ContainsKey($Folder)) {
        $foldersToProcess = @($Folder)
    } else {
        Write-Host "ERROR: Invalid folder name: $Folder" -ForegroundColor Red
        Write-Host "Valid options: Desktop, Downloads, Documents, All" -ForegroundColor Yellow
        exit 1
    }
}

# Custom restore path
if ($RestorePath -ne "") {
    if (-not (Test-Path $RestorePath)) {
        Write-Host "Creating restore directory: $RestorePath" -ForegroundColor Cyan
        New-Item -ItemType Directory -Path $RestorePath -Force | Out-Null
    }
    Write-Host "Files will be restored to: $RestorePath" -ForegroundColor Yellow
    Write-Host ""
}

# Generate SAS token for container (valid for 1 day)
Write-Host "Generating SAS token..." -ForegroundColor Cyan
$sasExpiry = (Get-Date).AddDays(1).ToString("yyyy-MM-dd")
$sasToken = az storage container generate-sas `
    --name $containerName `
    --account-name $storageAccountName `
    --account-key $storageKey `
    --permissions "rl" `
    --expiry $sasExpiry `
    --output tsv 2>&1

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to generate SAS token" -ForegroundColor Red
    exit 1
}

$storageUrl = "https://$storageAccountName.blob.core.windows.net/$containerName`?$sasToken"
Write-Host "[OK] SAS token generated (valid for 1 day)" -ForegroundColor Green
Write-Host ""

# Confirm restore operation
Write-Host "======================================" -ForegroundColor Yellow
Write-Host "Restore Summary" -ForegroundColor Yellow
Write-Host "======================================" -ForegroundColor Yellow
Write-Host "Folders to restore: $($foldersToProcess -join ', ')" -ForegroundColor White
if ($RestorePath -ne "") {
    Write-Host "Restore location: $RestorePath" -ForegroundColor White
} else {
    Write-Host "Restore location: Original locations" -ForegroundColor White
}
if ($Overwrite) {
    Write-Host "Overwrite mode: Yes (existing files will be overwritten)" -ForegroundColor Yellow
} else {
    Write-Host "Overwrite mode: No (existing files will be skipped)" -ForegroundColor Yellow
}
Write-Host ""

$confirm = Read-Host "Do you want to proceed with the restore? (Y/N)"
if ($confirm -ne "Y" -and $confirm -ne "y") {
    Write-Host "Restore cancelled." -ForegroundColor Yellow
    exit 0
}
Write-Host ""

# Restore each folder
$restoreLog = @()
$totalFiles = 0
$totalSize = 0

foreach ($folderName in $foldersToProcess) {
    $folder = $foldersToRestore[$folderName]
    
    # Determine restore path
    if ($RestorePath -ne "") {
        $restoreDestination = Join-Path $RestorePath $folderName
    } else {
        $restoreDestination = $folder.LocalPath
    }
    
    # Create destination directory if it doesn't exist
    if (-not (Test-Path $restoreDestination)) {
        Write-Host "Creating directory: $restoreDestination" -ForegroundColor Cyan
        New-Item -ItemType Directory -Path $restoreDestination -Force | Out-Null
    }
    
    Write-Host "======================================" -ForegroundColor Cyan
    Write-Host "Restoring: $folderName" -ForegroundColor Cyan
    Write-Host "Source: $containerName/$($folder.ContainerPath)" -ForegroundColor White
    Write-Host "Destination: $restoreDestination" -ForegroundColor White
    Write-Host ""
    
    $startTime = Get-Date
    $sourceUrl = "$storageUrl/$($folder.ContainerPath)/"
    
    # Prepare AzCopy command
    $azCopyArgs = @(
        "copy",
        "`"$sourceUrl`"",
        "`"$restoreDestination`"",
        "--recursive"
    )
    
    if ($Overwrite) {
        $azCopyArgs += "--overwrite=true"
    } else {
        $azCopyArgs += "--overwrite=false"
    }
    
    # Run AzCopy
    Write-Host "Starting download..." -ForegroundColor Cyan
    $azCopyCommand = "$azCopyPath $($azCopyArgs -join ' ')"
    Invoke-Expression $azCopyCommand
    
    $endTime = Get-Date
    $duration = $endTime - $startTime
    
    # Count restored files
    if (Test-Path $restoreDestination) {
        $fileCount = (Get-ChildItem -Path $restoreDestination -Recurse -File -ErrorAction SilentlyContinue).Count
        $folderSize = (Get-ChildItem -Path $restoreDestination -Recurse -ErrorAction SilentlyContinue | 
                       Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
        
        $totalFiles += $fileCount
        $totalSize += $folderSize
        
        $restoreLog += [PSCustomObject]@{
            Folder = $folderName
            Files = $fileCount
            SizeGB = [math]::Round($folderSize / 1GB, 2)
            Duration = "$($duration.Minutes)m $($duration.Seconds)s"
            Destination = $restoreDestination
            Status = if ($LASTEXITCODE -eq 0) { "Success" } else { "Failed" }
        }
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "[OK] $folderName restore completed in $($duration.Minutes)m $($duration.Seconds)s" -ForegroundColor Green
        } else {
            Write-Host "[ERROR] $folderName restore failed" -ForegroundColor Red
        }
    } else {
        Write-Host "[ERROR] Destination directory not accessible: $restoreDestination" -ForegroundColor Red
    }
    Write-Host ""
}

# Summary
Write-Host "======================================" -ForegroundColor Green
Write-Host "Restore Summary" -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Green
Write-Host ""
$restoreLog | Format-Table -AutoSize
Write-Host ""
Write-Host "Total Files Restored: $totalFiles" -ForegroundColor White
Write-Host "Total Size: $([math]::Round($totalSize / 1GB, 2)) GB" -ForegroundColor White
Write-Host ""
Write-Host "Storage Account: $storageAccountName" -ForegroundColor White
Write-Host "Container: $containerName" -ForegroundColor White
Write-Host ""

# Save restore log
$restoreLog | ConvertTo-Json | Out-File -FilePath "restore-log.json" -Encoding UTF8
Write-Host "Restore log saved to: restore-log.json" -ForegroundColor Yellow
Write-Host ""

