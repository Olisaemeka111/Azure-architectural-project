# Extract Failed Files from AzCopy Backup Logs

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Failed Files Report" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

$logDir = "$env:USERPROFILE\.azcopy"
$failedFiles = @()

# Find recent AzCopy log files (exclude scanning logs)
Write-Host "Scanning AzCopy logs..." -ForegroundColor Cyan
$logFiles = Get-ChildItem -Path $logDir -Filter "*.log" -Exclude "*scanning*" | 
    Sort-Object LastWriteTime -Descending | 
    Select-Object -First 2

if (-not $logFiles) {
    Write-Host "ERROR: No AzCopy log files found in $logDir" -ForegroundColor Red
    exit 1
}

Write-Host "Found $($logFiles.Count) log file(s)" -ForegroundColor Green
Write-Host ""

foreach ($logFile in $logFiles) {
    Write-Host "Processing: $($logFile.Name)" -ForegroundColor Yellow
    
    $logContent = Get-Content $logFile.FullName
    
    # Look for UPLOADFAILED entries
    $failedEntries = $logContent | Select-String -Pattern "UPLOADFAILED|FAILED" | Where-Object { $_.Line -match "UPLOADFAILED" }
    
    foreach ($entry in $failedEntries) {
        # Extract file path from log entry
        # Format: ERR: [P#0-T#456] UPLOADFAILED: \\?\C:\Users\olisa\Downloads\file.docx : 000 : Error message
        if ($entry.Line -match 'UPLOADFAILED:\s*(.+?)\s*:\s*\d+\s*:\s*(.+)') {
            $filePath = $matches[1].Trim()
            $errorMsg = $matches[2].Trim()
            
            # Clean up the path (remove \\?\ prefix if present)
            $filePath = $filePath -replace '^\\\\\?\\', ''
            
            # Determine folder
            $folder = "Unknown"
            if ($filePath -match '\\Downloads\\') { $folder = "Downloads" }
            elseif ($filePath -match '\\Documents\\') { $folder = "Documents" }
            elseif ($filePath -match '\\Desktop\\') { $folder = "Desktop" }
            
            $failedFiles += [PSCustomObject]@{
                Folder = $folder
                File = $filePath
                Error = $errorMsg
                LogFile = $logFile.Name
            }
        }
    }
}

# Display results
Write-Host "======================================" -ForegroundColor Green
Write-Host "Failed Files Summary" -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Green
Write-Host ""

if ($failedFiles.Count -eq 0) {
    Write-Host "No failed files found in logs." -ForegroundColor Yellow
    Write-Host "Note: The backup completed successfully!" -ForegroundColor Green
} else {
    Write-Host "Total Failed Files: $($failedFiles.Count)" -ForegroundColor Red
    Write-Host ""
    
    # Group by folder
    $byFolder = $failedFiles | Group-Object Folder
    
    foreach ($group in $byFolder) {
        Write-Host "--- $($group.Name) Folder ($($group.Count) failed) ---" -ForegroundColor Cyan
        foreach ($file in $group.Group) {
            Write-Host ""
            Write-Host "  File: $($file.File)" -ForegroundColor White
            Write-Host "  Error: $($file.Error)" -ForegroundColor Yellow
        }
        Write-Host ""
    }
    
    # Save to files
    $failedFiles | Export-Csv -Path "failed-files.csv" -NoTypeInformation
    $failedFiles | ConvertTo-Json -Depth 3 | Out-File -FilePath "failed-files.json" -Encoding UTF8
    
    Write-Host "======================================" -ForegroundColor Green
    Write-Host "Failed files list saved to:" -ForegroundColor Yellow
    Write-Host "  - failed-files.csv" -ForegroundColor White
    Write-Host "  - failed-files.json" -ForegroundColor White
    Write-Host ""
    
    # Summary by error type
    Write-Host "======================================" -ForegroundColor Cyan
    Write-Host "Error Summary" -ForegroundColor Cyan
    Write-Host "======================================" -ForegroundColor Cyan
    $errorTypes = $failedFiles | Group-Object { 
        if ($_.Error -match "being used by another process") { "File in use" }
        elseif ($_.Error -match "access denied|permission") { "Permission denied" }
        elseif ($_.Error -match "not found") { "File not found" }
        else { "Other" }
    }
    
    foreach ($errorType in $errorTypes) {
        Write-Host "$($errorType.Name): $($errorType.Count) file(s)" -ForegroundColor White
    }
    Write-Host ""
}

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Recommendations" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""
if ($failedFiles.Count -gt 0) {
    Write-Host "To retry failed files:" -ForegroundColor Yellow
    Write-Host "1. Close any applications that might be using these files" -ForegroundColor White
    Write-Host "2. Run the backup script again: .\backup-laptop.ps1" -ForegroundColor White
    Write-Host "3. AzCopy will only upload new/changed files on subsequent runs" -ForegroundColor White
} else {
    Write-Host "All files backed up successfully!" -ForegroundColor Green
}
Write-Host ""
