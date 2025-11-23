# Quick Start Guide

Get your multi-region Azure architecture up and running in 5 steps.

## Prerequisites

- Azure subscription
- Terraform >= 1.0
- Azure CLI

## 5-Minute Setup

### 1. Authenticate to Azure

```bash
az login
az account set --subscription "Your-Subscription-Name"
```

### 2. Configure Variables

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your settings
```

### 3. Set Passwords (Don't store in files!)

```bash
# Windows PowerShell
$env:TF_VAR_admin_password = "YourPassword123!"
$env:TF_VAR_sql_admin_password = "YourSQLPassword123!"

# Linux/macOS
export TF_VAR_admin_password="YourPassword123!"
export TF_VAR_sql_admin_password="YourSQLPassword123!"
```

### 4. Deploy

```bash
terraform init
terraform plan
terraform apply
```

⏱️ **Deployment time**: 45-60 minutes

### 5. Get Outputs

```bash
terraform output
```

## What Gets Deployed?

- ✅ 2 Azure regions (Primary & Secondary)
- ✅ 12 Application VMs (web + business tiers)
- ✅ 4 SQL Server VMs (Always On)
- ✅ 4 Domain Controllers (Active Directory)
- ✅ 6 Load Balancers
- ✅ 2 Azure Bastion hosts
- ✅ Traffic Manager (global routing)
- ✅ Cloud Witness storage
- ✅ VNet peering between regions
- ✅ Network Security Groups

## Cost Estimate

💰 **~$3,280/month** (varies by region and configuration)

## Next Steps

After deployment, you need to configure:

1. **Active Directory** - Promote domain controllers
2. **SQL Always On** - Configure availability groups
3. **Application VMs** - Join domain and deploy apps

📖 See [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) for detailed post-deployment steps.

## Important Files

| File | Purpose |
|------|---------|
| `main.tf` | Main infrastructure code |
| `variables.tf` | Input variables |
| `terraform.tfvars` | Your configuration |
| `README.md` | Complete documentation |
| `DEPLOYMENT_GUIDE.md` | Step-by-step deployment |
| `ARCHITECTURE.md` | Architecture details |

## Common Commands

```bash
# View current state
terraform show

# View outputs
terraform output

# Update infrastructure
terraform apply

# Destroy everything (⚠️ WARNING!)
terraform destroy
```

## Need Help?

- 📖 Read the [full README](README.md)
- 📋 Follow the [deployment guide](DEPLOYMENT_GUIDE.md)
- 🏗️ Review the [architecture docs](ARCHITECTURE.md)

## Security Reminder

⚠️ **NEVER commit passwords to git!**

Use environment variables or Azure Key Vault for sensitive data.

---

Ready to deploy? Run `terraform init` to get started!

