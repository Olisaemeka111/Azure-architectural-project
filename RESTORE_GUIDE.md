# Restore Guide - Restore Files from Azure Storage

This guide explains how to restore your backed up Desktop, Downloads, and Documents folders from Azure Storage.

## Quick Start

### Restore All Folders

Restore all folders to their original locations:

```powershell
.\restore-laptop.ps1
```

### Restore Specific Folder

Restore only one folder:

```powershell
# Restore Desktop only
.\restore-laptop.ps1 -Folder Desktop

# Restore Downloads only
.\restore-laptop.ps1 -Folder Downloads

# Restore Documents only
.\restore-laptop.ps1 -Folder Documents
```

### Restore to Different Location

Restore files to a custom location instead of original folders:

```powershell
.\restore-laptop.ps1 -RestorePath "C:\RestoredFiles"
```

This will create:
```
C:\RestoredFiles\
├── Desktop\
├── Downloads\
└── Documents\
```

### Overwrite Existing Files

By default, existing files are skipped. To overwrite them:

```powershell
.\restore-laptop.ps1 -Overwrite
```

### Combine Options

```powershell
# Restore only Desktop to a custom location, overwriting existing files
.\restore-laptop.ps1 -Folder Desktop -RestorePath "C:\RestoredFiles" -Overwrite
```

## Parameters

| Parameter | Description | Required | Default |
|-----------|-------------|----------|---------|
| `-Folder` | Folder to restore: Desktop, Downloads, Documents, or All | No | All |
| `-Overwrite` | Overwrite existing files | No | Skip existing files |
| `-RestorePath` | Custom restore location | No | Original locations |

## Examples

### Example 1: Full Restore (Default)
```powershell
.\restore-laptop.ps1
```
- Restores all folders (Desktop, Downloads, Documents)
- To original locations
- Skips existing files

### Example 2: Restore Desktop Only
```powershell
.\restore-laptop.ps1 -Folder Desktop
```
- Restores only Desktop folder
- To original location
- Skips existing files

### Example 3: Restore with Overwrite
```powershell
.\restore-laptop.ps1 -Overwrite
```
- Restores all folders
- To original locations
- **Overwrites** existing files

### Example 4: Restore to Backup Location
```powershell
.\restore-laptop.ps1 -RestorePath "D:\BackupRestore"
```
- Restores all folders
- To `D:\BackupRestore\Desktop`, `D:\BackupRestore\Downloads`, etc.
- Skips existing files

### Example 5: Selective Restore with Overwrite
```powershell
.\restore-laptop.ps1 -Folder Documents -RestorePath "C:\Temp\RestoredDocs" -Overwrite
```
- Restores only Documents folder
- To `C:\Temp\RestoredDocs\Documents`
- Overwrites existing files

## Restore Process

1. **Verification**: Script checks for AzCopy and backup configuration
2. **Authentication**: Generates SAS token for Azure Storage access
3. **Confirmation**: Shows restore summary and asks for confirmation
4. **Download**: Uses AzCopy to download files from Azure Storage
5. **Summary**: Displays restore statistics and saves log

## File Conflict Handling

### Default Behavior (Skip)
- Existing files are **not** overwritten
- New files are downloaded
- Useful for incremental restore without losing local changes

### Overwrite Mode
- Existing files are **overwritten** with backed up versions
- Use when you want to restore to exact backup state
- **Warning**: Local changes will be lost!

## Restore Logs

After each restore, a log file is created: `restore-log.json`

Contains:
- Folders restored
- Number of files
- Total size
- Duration
- Destination paths
- Status (Success/Failed)

## Troubleshooting

### AzCopy Not Found
```
ERROR: AzCopy not found. Please install AzCopy first.
```

**Solution:**
1. Run `backup-laptop.ps1` first (it will download AzCopy)
2. Or manually download from: https://aka.ms/downloadazcopy-v10-windows

### Configuration File Missing
```
ERROR: backup-storage-config.json not found.
```

**Solution:**
- Ensure you've run `create-backup-storage.ps1` and `backup-laptop.ps1` first
- The configuration file is created during initial setup

### SAS Token Expired
```
ERROR: Failed to generate SAS token
```

**Solution:**
- Check Azure CLI authentication: `az account show`
- Re-authenticate if needed: `az login`

### Access Denied
```
ERROR: Destination directory not accessible
```

**Solution:**
- Run PowerShell as Administrator
- Check folder permissions
- Ensure destination path exists or is writable

### Network Issues
If download fails or is slow:
- Check internet connection
- Verify Azure Storage account is accessible
- Try restoring one folder at a time

## Best Practices

1. **Test Restore First**: Restore to a test location first to verify files
   ```powershell
   .\restore-laptop.ps1 -RestorePath "C:\TestRestore"
   ```

2. **Selective Restore**: Restore only what you need
   ```powershell
   .\restore-laptop.ps1 -Folder Documents
   ```

3. **Backup Before Overwrite**: If using `-Overwrite`, backup current files first
   ```powershell
   # Backup current Desktop
   Copy-Item "$env:USERPROFILE\Desktop" "C:\DesktopBackup" -Recurse
   
   # Then restore with overwrite
   .\restore-laptop.ps1 -Folder Desktop -Overwrite
   ```

4. **Verify Restored Files**: Check the restore log and verify files after restore

## Restore Scenarios

### Scenario 1: Lost Files
You accidentally deleted some files and want to restore them.

```powershell
# Restore to original location, skip existing (won't overwrite current files)
.\restore-laptop.ps1 -Folder Desktop
```

### Scenario 2: Complete System Restore
You reinstalled Windows and want to restore everything.

```powershell
# Restore all folders to original locations
.\restore-laptop.ps1 -Overwrite
```

### Scenario 3: Compare Versions
You want to see what's in the backup without affecting current files.

```powershell
# Restore to a separate location
.\restore-laptop.ps1 -RestorePath "C:\BackupComparison"
```

### Scenario 4: Selective File Recovery
You only need files from one folder.

```powershell
# Restore only Downloads
.\restore-laptop.ps1 -Folder Downloads
```

## Cost Considerations

**Data Transfer Costs:**
- First 5 GB/month: Free
- Next 10 TB: ~$0.087 per GB
- Restoring 100 GB: ~$8.70 (one-time)

**Note**: Restore operations download data from Azure, which may incur egress charges depending on your subscription.

## Security

- SAS tokens are valid for 1 day only
- Container is private (no public access)
- Files are encrypted in transit (HTTPS)
- Files are encrypted at rest in Azure Storage

## Support

If you encounter issues:
1. Check the restore log: `restore-log.json`
2. Verify Azure Storage account exists: `az storage account show --name <name>`
3. Check Azure CLI status: `az account show`
4. Review error messages in the console output

