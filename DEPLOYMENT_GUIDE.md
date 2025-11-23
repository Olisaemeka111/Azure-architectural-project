# Step-by-Step Deployment Guide

This guide provides detailed instructions for deploying the multi-region high availability Azure architecture.

## Prerequisites Checklist

- [ ] Azure subscription with Owner or Contributor role
- [ ] Terraform >= 1.0 installed
- [ ] Azure CLI installed and logged in
- [ ] Sufficient Azure quota for resources (especially VMs and Public IPs)
- [ ] Decided on Azure regions (recommend paired regions)

## Estimated Time

- **Infrastructure Deployment**: 45-60 minutes
- **Post-Configuration**: 2-3 hours
- **Total**: 3-4 hours for complete setup

## Estimated Cost

### Monthly Running Costs (approximate)

| Component | Count | Cost/Month (USD) |
|-----------|-------|------------------|
| VMs (Standard_D2s_v3) | 12 | ~$1,200 |
| SQL VMs (Standard_E4s_v3) | 4 | ~$1,600 |
| Load Balancers | 6 | ~$100 |
| Azure Bastion | 2 | ~$280 |
| Storage & Networking | - | ~$100 |
| **Total** | - | **~$3,280/month** |

*Note: Costs vary by region and usage. Use Azure Pricing Calculator for accurate estimates.*

## Step 1: Prepare Your Environment

### 1.1 Install Prerequisites

**Terraform:**
```bash
# Windows (using Chocolatey)
choco install terraform

# macOS (using Homebrew)
brew install terraform

# Linux
wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
unzip terraform_1.6.0_linux_amd64.zip
sudo mv terraform /usr/local/bin/
```

**Azure CLI:**
```bash
# Windows (using MSI installer)
# Download from https://aka.ms/installazurecliwindows

# macOS
brew install azure-cli

# Linux
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
```

### 1.2 Authenticate to Azure

```bash
# Login to Azure
az login

# Set the subscription (if you have multiple)
az account set --subscription "Your-Subscription-Name"

# Verify current subscription
az account show
```

### 1.3 Register Required Resource Providers

```bash
az provider register --namespace Microsoft.Compute
az provider register --namespace Microsoft.Network
az provider register --namespace Microsoft.Storage
az provider register --namespace Microsoft.SqlVirtualMachine
```

## Step 2: Configure the Deployment

### 2.1 Create terraform.tfvars

```bash
cp terraform.tfvars.example terraform.tfvars
```

### 2.2 Edit Configuration

Open `terraform.tfvars` and customize:

```hcl
project_name = "mycompany-ha"

# Choose Azure regions (recommend paired regions)
primary_region   = "East US"
secondary_region = "West US"

# Adjust VM sizes based on workload
web_tier_vm_size      = "Standard_D2s_v3"  # 2 vCPUs, 8GB RAM
business_tier_vm_size = "Standard_D4s_v3"  # 4 vCPUs, 16GB RAM
sql_vm_size           = "Standard_E8s_v3"  # 8 vCPUs, 64GB RAM

# Network configuration (adjust if conflicts with existing networks)
primary_vnet_address_space = ["10.0.0.0/16"]
secondary_vnet_address_space = ["10.1.0.0/16"]

# Domain configuration
domain_name = "yourdomain.local"

tags = {
  Environment = "Production"
  Department  = "IT"
  CostCenter  = "12345"
  Owner       = "your-email@company.com"
}
```

### 2.3 Set Secure Credentials

**IMPORTANT**: Do NOT put passwords in terraform.tfvars!

Use environment variables:

```bash
# Windows PowerShell
$env:TF_VAR_admin_password = "YourComplexPassword123!"
$env:TF_VAR_sql_admin_password = "YourSQLPassword123!"

# Linux/macOS
export TF_VAR_admin_password="YourComplexPassword123!"
export TF_VAR_sql_admin_password="YourSQLPassword123!"
```

Password requirements:
- At least 12 characters
- Mix of uppercase, lowercase, numbers, and special characters
- No common words or patterns

## Step 3: Initialize Terraform

```bash
# Initialize Terraform
terraform init

# Expected output: "Terraform has been successfully initialized!"
```

This downloads the Azure provider and prepares your workspace.

## Step 4: Plan the Deployment

```bash
# Create an execution plan
terraform plan -out=tfplan

# Review the plan carefully
# Expected: ~150+ resources to be created
```

Review the plan output for:
- Correct region names
- Appropriate VM sizes
- Network address spaces don't overlap with existing networks

## Step 5: Deploy Infrastructure

```bash
# Apply the plan
terraform apply tfplan

# Or apply directly (will prompt for confirmation)
terraform apply
```

**What to Expect:**
- Deployment will take 45-60 minutes
- You'll see progress in the terminal
- Resources are created in parallel where possible

**Monitor Progress:**
- Watch terminal output
- Check Azure Portal for resource creation
- Common sequence:
  1. Resource groups (1 min)
  2. Networks and NSGs (5 min)
  3. VMs and disks (30-40 min)
  4. Load balancers (5 min)
  5. Traffic Manager (2 min)

## Step 6: Verify Deployment

### 6.1 Check Terraform Outputs

```bash
terraform output
```

Save these values - you'll need them for configuration.

### 6.2 Verify in Azure Portal

1. Navigate to Azure Portal
2. Check resource groups:
   - `{project_name}-primary-rg`
   - `{project_name}-secondary-rg`
3. Verify VMs are running
4. Check load balancer health probes (will be unhealthy until configured)

## Step 7: Post-Deployment Configuration

### 7.1 Configure Primary Domain Controller

1. **Connect via Bastion:**
   - Azure Portal → Primary Bastion
   - Connect to `{project_name}-primary-dc-1`

2. **Promote to Domain Controller:**
   ```powershell
   # Install AD DS role
   Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
   
   # Promote to DC (creates new forest)
   Install-ADDSForest `
     -DomainName "yourdomain.local" `
     -DomainNetbiosName "YOURDOMAIN" `
     -SafeModeAdministratorPassword (ConvertTo-SecureString -AsPlainText "YourDSRMPassword123!" -Force) `
     -InstallDns `
     -Force
   
   # VM will restart
   ```

3. **Wait for restart** (3-5 minutes)

### 7.2 Configure Additional Domain Controllers

Repeat for each DC:
- `{project_name}-primary-dc-2`
- `{project_name}-secondary-dc-1`
- `{project_name}-secondary-dc-2`

```powershell
# Join as replica DC
Install-ADDSDomainController `
  -DomainName "yourdomain.local" `
  -SafeModeAdministratorPassword (ConvertTo-SecureString -AsPlainText "YourDSRMPassword123!" -Force) `
  -Credential (Get-Credential) `
  -InstallDns `
  -Force
```

### 7.3 Configure SQL Server Always On

#### Step 1: Join SQL VMs to Domain

For each SQL VM:
```powershell
$domain = "yourdomain.local"
$password = "YourAdminPassword123!" | ConvertTo-SecureString -AsPlainText -Force
$username = "$domain\azureadmin"
$credential = New-Object System.Management.Automation.PSCredential($username,$password)

Add-Computer -DomainName $domain -Credential $credential -Restart -Force
```

#### Step 2: Enable Failover Clustering

On each SQL VM:
```powershell
Install-WindowsFeature -Name Failover-Clustering -IncludeManagementTools
```

#### Step 3: Create Cluster

On primary SQL VM 1:
```powershell
# Create cluster using Cloud Witness
New-Cluster -Name "SQLCluster" -Node "sql-1", "sql-2" -StaticAddress "10.0.3.10"

# Configure Cloud Witness (use storage account from outputs)
Set-ClusterQuorum -CloudWitness `
  -AccountName "witnessStorageAccount" `
  -AccessKey "YourStorageKey"
```

#### Step 4: Enable Always On

On each SQL VM:
```powershell
Enable-SqlAlwaysOn -ServerInstance "localhost" -Force
```

#### Step 5: Create Availability Group

Using SQL Server Management Studio:
1. Connect to primary SQL instance
2. Right-click "Always On High Availability" → "New Availability Group Wizard"
3. Add databases
4. Specify replicas (primary and secondary SQL VMs)
5. Configure synchronous commit for primary region
6. Configure asynchronous commit for secondary region
7. Set up listener using internal load balancer IP

### 7.4 Configure Web and Business Tier VMs

For each web and business VM:

```powershell
# Join to domain
Add-Computer -DomainName "yourdomain.local" -Credential (Get-Credential) -Restart

# Install IIS (web tier only)
Install-WindowsFeature -Name Web-Server -IncludeManagementTools

# Install .NET (if needed)
Install-WindowsFeature -Name NET-Framework-45-Core
```

### 7.5 Update VNet DNS Settings

Update both VNets to use domain controllers as DNS:

```bash
# Get DC IPs from Terraform outputs
terraform output primary_ad_vm_names

# Update primary VNet DNS
az network vnet update \
  --resource-group "{project_name}-primary-rg" \
  --name "{project_name}-primary-vnet" \
  --dns-servers 10.0.5.10 10.0.5.11

# Update secondary VNet DNS
az network vnet update \
  --resource-group "{project_name}-secondary-rg" \
  --name "{project_name}-secondary-vnet" \
  --dns-servers 10.1.5.10 10.1.5.11
```

## Step 8: Deploy Your Application

1. **Prepare application package**
2. **Deploy to web tier VMs** via Bastion or automated deployment
3. **Configure connection strings** to use SQL listener
4. **Test application functionality**

## Step 9: Configure Monitoring

### 9.1 Enable Azure Monitor

```bash
# Create Log Analytics Workspace
az monitor log-analytics workspace create \
  --resource-group "{project_name}-primary-rg" \
  --workspace-name "{project_name}-law"
```

### 9.2 Enable VM Insights

For each VM via Portal:
1. Navigate to VM → Monitoring → Insights
2. Click "Enable"
3. Select Log Analytics workspace

### 9.3 Set Up Alerts

Configure alerts for:
- VM CPU > 80%
- Disk space < 10%
- SQL AG health
- Load balancer health probe failures

## Step 10: Testing

### 10.1 Test Application Access

```bash
# Get Traffic Manager FQDN
terraform output traffic_manager_fqdn

# Test access
curl http://{traffic-manager-fqdn}
```

### 10.2 Test Failover

1. Stop primary region web VMs
2. Verify Traffic Manager routes to secondary
3. Check application remains accessible
4. Restart primary VMs

### 10.3 Test SQL Replication

1. Insert data in primary SQL
2. Verify replication to secondary
3. Test manual AG failover

## Step 11: Secure the Environment

- [ ] Review NSG rules
- [ ] Enable Azure Security Center
- [ ] Configure Azure Backup
- [ ] Enable disk encryption
- [ ] Set up Azure Key Vault for secrets
- [ ] Configure Azure Policy
- [ ] Review audit logs
- [ ] Document credentials securely

## Troubleshooting

### Issue: Deployment Fails with Quota Error

**Solution:**
```bash
# Check quota
az vm list-usage --location "East US" -o table

# Request quota increase in Azure Portal
```

### Issue: VMs Not Joining Domain

**Checklist:**
- DNS servers set correctly on VNet
- Domain controllers reachable
- Domain functional
- Correct credentials used

### Issue: SQL Always On Not Working

**Checklist:**
- All SQL VMs domain-joined
- Failover Clustering installed
- SQL Server service account has proper permissions
- Listener IP matches load balancer IP
- Health probe responding on correct port

## Backup and Disaster Recovery

### Set Up Backups

```bash
# Create Recovery Services Vault
az backup vault create \
  --resource-group "{project_name}-primary-rg" \
  --name "{project_name}-vault" \
  --location "East US"

# Enable backup for VMs
az backup protection enable-for-vm \
  --resource-group "{project_name}-primary-rg" \
  --vault-name "{project_name}-vault" \
  --vm "{vm-name}" \
  --policy-name DefaultPolicy
```

## Maintenance

### Regular Tasks

- **Weekly**: Review monitoring alerts
- **Monthly**: Apply Windows updates (one region at a time)
- **Quarterly**: Test DR failover procedures
- **Annually**: Review and optimize costs

## Next Steps

1. Document your specific application configuration
2. Create runbooks for common operations
3. Train team on failover procedures
4. Schedule regular DR drills
5. Review and optimize costs

## Support

For issues:
1. Check Azure Service Health
2. Review Activity Logs in Azure Portal
3. Check Terraform state: `terraform show`
4. Review this guide's troubleshooting section

---

**Congratulations!** Your multi-region high availability architecture is now deployed and configured.

