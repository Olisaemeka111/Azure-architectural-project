# Environment Management Guide

This project includes three pre-configured environment files for different deployment scenarios.

## Available Environments

| Environment | File | Purpose | Cost/Month |
|-------------|------|---------|------------|
| **Development** | `terraform.tfvars.dev` | Cost-optimized for dev/test | ~$600-800 |
| **Staging** | `terraform.tfvars.staging` | Pre-production testing | ~$2,000-2,500 |
| **Production** | `terraform.tfvars.prod` | Full HA production setup | ~$3,800-4,500 |

## Environment Comparison

### Development Environment

**Purpose**: Cost-effective environment for development and testing

**Characteristics:**
- ✅ Smaller VM SKUs (B-series burstable)
- ✅ Single region focus (both regions set to East US to minimize costs)
- ✅ Reduced compute resources
- ✅ Suitable for testing and development
- ✅ Can implement auto-shutdown policies

**VM Sizes:**
- Web/Business: Standard_B2s (2 vCPU, 4GB RAM)
- SQL: Standard_D2s_v3 (2 vCPU, 8GB RAM)
- AD: Standard_B2s (2 vCPU, 4GB RAM)

**Network:**
- Primary: 10.10.0.0/16
- Secondary: 10.11.0.0/16

**Domain:** dev.contoso.local

---

### Staging Environment

**Purpose**: Pre-production environment that mirrors production

**Characteristics:**
- ✅ Production-like configuration
- ✅ Multi-region setup (East US + Central US)
- ✅ Medium-tier VM SKUs
- ✅ Full testing of deployment procedures
- ✅ Performance and load testing

**VM Sizes:**
- Web/Business: Standard_D2s_v3 (2 vCPU, 8GB RAM)
- SQL: Standard_E4s_v3 (4 vCPU, 32GB RAM)
- AD: Standard_D2s_v3 (2 vCPU, 8GB RAM)

**Network:**
- Primary: 10.20.0.0/16
- Secondary: 10.21.0.0/16

**Domain:** staging.contoso.local

---

### Production Environment

**Purpose**: Full high-availability production deployment

**Characteristics:**
- ✅ Largest VM SKUs for performance
- ✅ Multi-region HA (East US + West US)
- ✅ Enhanced security and compliance
- ✅ Full monitoring and alerting
- ✅ Backup and disaster recovery
- ✅ 99.95% SLA target

**VM Sizes:**
- Web/Business: Standard_D4s_v3 (4 vCPU, 16GB RAM)
- SQL: Standard_E8s_v3 (8 vCPU, 64GB RAM)
- AD: Standard_D2s_v3 (2 vCPU, 8GB RAM)

**Network:**
- Primary: 10.0.0.0/16
- Secondary: 10.1.0.0/16

**Domain:** contoso.com

## Usage

### Deploying to a Specific Environment

#### Option 1: Using -var-file Flag (Recommended)

```bash
# Deploy to Development
terraform apply -var-file="terraform.tfvars.dev"

# Deploy to Staging
terraform apply -var-file="terraform.tfvars.staging"

# Deploy to Production
terraform apply -var-file="terraform.tfvars.prod"
```

#### Option 2: Copying to terraform.tfvars

```bash
# For Development
cp terraform.tfvars.dev terraform.tfvars
terraform apply

# For Staging
cp terraform.tfvars.staging terraform.tfvars
terraform apply

# For Production
cp terraform.tfvars.prod terraform.tfvars
terraform apply
```

### Setting Environment-Specific Credentials

**Development:**
```powershell
# Windows PowerShell
$env:TF_VAR_admin_password = "DevPassword123!"
$env:TF_VAR_sql_admin_password = "DevSQLPassword123!"

# Linux/macOS
export TF_VAR_admin_password="DevPassword123!"
export TF_VAR_sql_admin_password="DevSQLPassword123!"
```

**Staging:**
```powershell
# Windows PowerShell
$env:TF_VAR_admin_password = "StagingPassword123!"
$env:TF_VAR_sql_admin_password = "StagingSQLPassword123!"
```

**Production (Using Azure Key Vault):**
```powershell
# Windows PowerShell
$env:TF_VAR_admin_password = $(az keyvault secret show --name admin-password --vault-name prod-vault --query value -o tsv)
$env:TF_VAR_sql_admin_password = $(az keyvault secret show --name sql-password --vault-name prod-vault --query value -o tsv)

# Linux/macOS
export TF_VAR_admin_password=$(az keyvault secret show --name admin-password --vault-name prod-vault --query value -o tsv)
export TF_VAR_sql_admin_password=$(az keyvault secret show --name sql-password --vault-name prod-vault --query value -o tsv)
```

## Workspace-Based Deployment (Alternative)

For more advanced environment management, use Terraform workspaces:

### Setup Workspaces

```bash
# Create workspaces
terraform workspace new dev
terraform workspace new staging
terraform workspace new prod

# List workspaces
terraform workspace list
```

### Deploy Using Workspaces

```bash
# Switch to and deploy development
terraform workspace select dev
terraform apply -var-file="terraform.tfvars.dev"

# Switch to and deploy staging
terraform workspace select staging
terraform apply -var-file="terraform.tfvars.staging"

# Switch to and deploy production
terraform workspace select prod
terraform apply -var-file="terraform.tfvars.prod"

# Check current workspace
terraform workspace show
```

### Benefits of Workspaces
- ✅ Separate state files per environment
- ✅ Prevents accidental cross-environment changes
- ✅ Easier to manage multiple environments
- ✅ Can deploy all environments from same directory

## State Management Per Environment

### Local State (Development Only)

```bash
# Each workspace has its own state file
terraform.tfstate.d/
├── dev/
│   └── terraform.tfstate
├── staging/
│   └── terraform.tfstate
└── prod/
    └── terraform.tfstate
```

### Remote State (Recommended for All)

Create separate state storage per environment:

```hcl
# For Development
backend "azurerm" {
  resource_group_name  = "terraform-state-dev-rg"
  storage_account_name = "tfstatedev12345"
  container_name       = "tfstate"
  key                  = "dev.tfstate"
}

# For Staging
backend "azurerm" {
  resource_group_name  = "terraform-state-staging-rg"
  storage_account_name = "tfstatestaging12345"
  container_name       = "tfstate"
  key                  = "staging.tfstate"
}

# For Production
backend "azurerm" {
  resource_group_name  = "terraform-state-prod-rg"
  storage_account_name = "tfstateprod12345"
  container_name       = "tfstate"
  key                  = "prod.tfstate"
}
```

## Environment-Specific Best Practices

### Development
- ✅ Auto-shutdown VMs after hours
- ✅ Use spot instances where possible
- ✅ Single region to reduce costs
- ✅ Smaller disk sizes
- ✅ Disable unnecessary features
- ✅ Clean up regularly

### Staging
- ✅ Mirror production configuration
- ✅ Use for performance testing
- ✅ Test disaster recovery procedures
- ✅ Validate deployment scripts
- ✅ Load testing environment
- ✅ Auto-shutdown on weekends

### Production
- ✅ Use Azure Reserved Instances
- ✅ Enable all security features
- ✅ Implement comprehensive monitoring
- ✅ Regular backups (geo-redundant)
- ✅ Change management process
- ✅ Regular DR drills
- ✅ 24/7 availability
- ✅ Enhanced security (Key Vault, encryption)

## Complete Deployment Example

### Deploy Development Environment

```bash
# Step 1: Select workspace (if using workspaces)
terraform workspace select dev

# Step 2: Set credentials
$env:TF_VAR_admin_password = "DevPassword123!"
$env:TF_VAR_sql_admin_password = "DevSQLPassword123!"

# Step 3: Initialize (first time only)
terraform init

# Step 4: Plan
terraform plan -var-file="terraform.tfvars.dev" -out=dev.tfplan

# Step 5: Review plan and apply
terraform apply dev.tfplan

# Step 6: Save outputs
terraform output > dev-outputs.txt
```

### Deploy Staging Environment

```bash
# Step 1: Select workspace
terraform workspace select staging

# Step 2: Set credentials
$env:TF_VAR_admin_password = "StagingPassword123!"
$env:TF_VAR_sql_admin_password = "StagingSQLPassword123!"

# Step 3: Plan
terraform plan -var-file="terraform.tfvars.staging" -out=staging.tfplan

# Step 4: Apply
terraform apply staging.tfplan

# Step 5: Save outputs
terraform output > staging-outputs.txt
```

### Deploy Production Environment

```bash
# Step 1: Select workspace
terraform workspace select prod

# Step 2: Set credentials from Key Vault
$env:TF_VAR_admin_password = $(az keyvault secret show --name admin-password --vault-name prod-vault --query value -o tsv)
$env:TF_VAR_sql_admin_password = $(az keyvault secret show --name sql-password --vault-name prod-vault --query value -o tsv)

# Step 3: Plan
terraform plan -var-file="terraform.tfvars.prod" -out=prod.tfplan

# Step 4: Review plan carefully (get approval if required)
# ... review process ...

# Step 5: Apply during maintenance window
terraform apply prod.tfplan

# Step 6: Save outputs securely
terraform output > prod-outputs.txt
```

## Environment Promotion

When promoting code from dev → staging → prod:

```bash
# 1. Test in development
terraform workspace select dev
terraform apply -var-file="terraform.tfvars.dev"

# 2. Validate and promote to staging
terraform workspace select staging
terraform apply -var-file="terraform.tfvars.staging"

# 3. After approval, deploy to production
terraform workspace select prod
terraform apply -var-file="terraform.tfvars.prod"
```

## Cleanup

### Destroy Development Environment

```bash
terraform workspace select dev
terraform destroy -var-file="terraform.tfvars.dev"
```

### Destroy Staging Environment

```bash
terraform workspace select staging
terraform destroy -var-file="terraform.tfvars.staging"
```

### Destroy Production (⚠️ EXTREME CAUTION!)

```bash
# Requires multiple confirmations and approvals
terraform workspace select prod
terraform destroy -var-file="terraform.tfvars.prod"
```

## Cost Management by Environment

| Resource Type | Dev (Monthly) | Staging (Monthly) | Prod (Monthly) |
|---------------|---------------|-------------------|----------------|
| Compute VMs | $300 | $1,200 | $2,400 |
| SQL VMs | $150 | $600 | $1,200 |
| Load Balancers | $50 | $100 | $150 |
| Azure Bastion | $100 | $280 | $280 |
| Networking | $50 | $100 | $150 |
| Storage | $50 | $100 | $150 |
| **Total** | **~$700** | **~$2,380** | **~$4,330** |

### Cost Optimization Tips

**Development:**
- Use auto-shutdown (save 60%+ during non-working hours)
- Deallocate VMs when not in use
- Use smaller VM SKUs

**Staging:**
- Auto-shutdown weekends (save 30%)
- Share with QA team to maximize utilization
- Use spot instances for non-critical workloads

**Production:**
- Purchase Reserved Instances (save 30-70%)
- Enable Azure Hybrid Benefit (save 40%)
- Right-size VMs based on actual metrics
- Use Azure Cost Management alerts

## Security Considerations

### Development
- Basic security controls
- Isolated from production data
- Test data only
- Lower compliance requirements

### Staging
- Production-like security
- Sanitized production data
- Full security testing
- Compliance validation

### Production
- Maximum security controls
- Azure Security Center Standard
- Azure Sentinel (SIEM)
- Disk encryption enabled
- Key Vault for secrets
- DDoS Protection Standard
- Compliance certifications (SOC2, HIPAA, etc.)

## Troubleshooting

### Wrong Environment Deployed

```bash
# Check current workspace
terraform workspace show

# Check what was deployed
terraform show

# Destroy if wrong environment
terraform destroy -var-file="terraform.tfvars.{env}"
```

### State File Conflicts

```bash
# Ensure you're in the correct workspace
terraform workspace list
terraform workspace select {correct-workspace}

# Refresh state
terraform refresh -var-file="terraform.tfvars.{env}"
```

## Summary

- 🔧 **Development**: Fast iteration, low cost
- 🧪 **Staging**: Production-like testing
- 🚀 **Production**: Full HA, compliance, monitoring

Choose the appropriate environment file for your deployment scenario and always use workspaces or separate directories to keep environments isolated.

---

**Best Practice**: Never deploy to production without testing in development and staging first!

