# Laptop Backup to Azure Storage

This solution backs up your Desktop, Downloads, and Documents folders to Azure Blob Storage.

## Features

- ✅ Automatic backup of Desktop, Downloads, and Documents folders
- ✅ Incremental sync (only uploads new/changed files)
- ✅ Secure storage with private containers
- ✅ Efficient transfer using AzCopy
- ✅ Backup logs and progress tracking

## Prerequisites

1. **Azure CLI** installed and authenticated
   ```powershell
   az login
   ```

2. **PowerShell** (Windows PowerShell 5.1 or PowerShell 7+)

## Setup Instructions

### Step 1: Create Storage Account

Run the setup script to create the Azure Storage Account:

```powershell
.\create-backup-storage.ps1
```

This will:
- Create a resource group: `laptop-backup-rg`
- Create a storage account with a unique name
- Create a private container: `laptop-backup`
- Save configuration to `backup-storage-config.json`

### Step 2: Run Backup

Backup your folders to Azure:

```powershell
.\backup-laptop.ps1
```

The script will:
- Automatically download AzCopy if not installed
- Sync Desktop, Downloads, and Documents folders
- Show progress and summary
- Save backup log to `backup-log.json`

## Folder Structure in Azure

Your files will be organized in Azure Storage as:

```
laptop-backup/
├── Desktop/
│   ├── file1.txt
│   ├── folder1/
│   └── ...
├── Downloads/
│   ├── file2.zip
│   └── ...
└── Documents/
    ├── document1.docx
    └── ...
```

## Incremental Backups

Simply run `backup-laptop.ps1` again anytime. AzCopy will:
- Only upload new files
- Only upload changed files
- Skip unchanged files (saves time and bandwidth)

## Cost Estimation

**Storage Costs (Standard LRS - Locally Redundant Storage):**
- First 50 TB: ~$0.0184 per GB/month
- Example: 100 GB = ~$1.84/month

**Data Transfer:**
- First 5 GB/month: Free
- Next 10 TB: ~$0.087 per GB

**Total Estimated Cost:**
- 100 GB storage: ~$1.84/month
- Minimal transfer (incremental): ~$0-5/month
- **Total: ~$2-7/month** (depending on data size and transfer)

## Restore Files

### Quick Restore (Recommended)

Use the restore script for easy file recovery:

```powershell
# Restore all folders to original locations
.\restore-laptop.ps1

# Restore specific folder
.\restore-laptop.ps1 -Folder Desktop

# Restore to custom location
.\restore-laptop.ps1 -RestorePath "C:\RestoredFiles"

# Restore with overwrite (replaces existing files)
.\restore-laptop.ps1 -Overwrite
```

📖 See [RESTORE_GUIDE.md](RESTORE_GUIDE.md) for detailed restore instructions and examples.

### Manual Restore Options

1. **Using Azure Portal:**
   - Navigate to your storage account
   - Open the `laptop-backup` container
   - Download files/folders as needed

2. **Using AzCopy:**
   ```powershell
   azcopy copy "https://<storage-account>.blob.core.windows.net/laptop-backup/Desktop" "C:\Users\<username>\Desktop" --recursive
   ```

3. **Using Azure Storage Explorer:**
   - Download from: https://azure.microsoft.com/features/storage-explorer/
   - Connect to your storage account
   - Browse and download files

## Configuration Files

- **`backup-storage-config.json`**: Contains storage account details (keep this secure!)
- **`backup-log.json`**: Contains backup history and statistics

## Security Notes

- The storage container is **private** (no public access)
- SAS tokens are generated with 1-year expiration
- Connection strings and keys are stored locally in `backup-storage-config.json`
- **Keep `backup-storage-config.json` secure** - it contains sensitive credentials

## Troubleshooting

### AzCopy Download Fails
- Manually download from: https://aka.ms/downloadazcopy-v10-windows
- Extract and add to PATH, or update the script with the path

### Storage Account Creation Fails
- Check Azure subscription has available quota
- Verify you're logged in: `az account show`
- Check resource group doesn't already exist with a different name

### Backup Fails
- Verify folders exist: `Test-Path $env:USERPROFILE\Desktop`
- Check internet connection
- Verify storage account exists: `az storage account show --name <name>`

## Scheduled Backups

To schedule automatic backups, use Windows Task Scheduler:

1. Open Task Scheduler
2. Create Basic Task
3. Trigger: Daily/Weekly
4. Action: Start a program
5. Program: `powershell.exe`
6. Arguments: `-File "C:\path\to\backup-laptop.ps1"`

## Cleanup

To delete the storage account and all backups:

```powershell
az group delete --name laptop-backup-rg --yes
Remove-Item backup-storage-config.json
Remove-Item backup-log.json
```

**Warning:** This will permanently delete all backed up files!

