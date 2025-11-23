# Backups

This directory contains backup-related scripts and logs moved from the repository root.

Files moved here:
- `backup-laptop.ps1` — local backup script.
- `backup-log.json` — backup log output.

Configuration guidance:
- `backup-storage-config.json` contains sensitive credentials (Azure Storage access key). It is intentionally excluded from the repository and listed in `.gitignore`.
- If you need a tracked template, use `backup-storage-config.example.json` and replace placeholders locally.

Security:
- Do NOT add secrets to the repository. Rotate keys immediately if they were ever committed.
- Use Azure Key Vault or CI/CD secret stores for runtime access to secrets.

Local workflow:
1. Keep `backup-storage-config.json` only on your local machine or in a secure store.
2. If you need to share non-sensitive configuration, create a sanitized `backup-storage-config.example.json` and commit that.
