# Environment Configuration Comparison

Quick reference guide comparing all three environment configurations.

## Side-by-Side Comparison

| Feature | Development | Staging | Production |
|---------|-------------|---------|------------|
| **Config File** | `terraform.tfvars.dev` | `terraform.tfvars.staging` | `terraform.tfvars.prod` |
| **Project Name** | ha-multiregion-dev | ha-multiregion-staging | ha-multiregion-prod |
| **Primary Region** | East US | East US | East US |
| **Secondary Region** | East US | Central US | West US |
| **Multi-Region HA** | ❌ No (same region) | ✅ Yes | ✅ Yes |
| **Primary VNet** | 10.10.0.0/16 | 10.20.0.0/16 | 10.0.0.0/16 |
| **Secondary VNet** | 10.11.0.0/16 | 10.21.0.0/16 | 10.1.0.0/16 |
| **Domain Name** | dev.contoso.local | staging.contoso.local | contoso.com |

## VM Sizes by Environment

### Web Tier VMs

| Environment | SKU | vCPUs | RAM | Type | $/Month (per VM) |
|-------------|-----|-------|-----|------|------------------|
| Development | Standard_B2s | 2 | 4GB | Burstable | ~$30 |
| Staging | Standard_D2s_v3 | 2 | 8GB | General Purpose | ~$70 |
| Production | Standard_D4s_v3 | 4 | 16GB | General Purpose | ~$140 |

### Business Tier VMs

| Environment | SKU | vCPUs | RAM | Type | $/Month (per VM) |
|-------------|-----|-------|-----|------|------------------|
| Development | Standard_B2s | 2 | 4GB | Burstable | ~$30 |
| Staging | Standard_D2s_v3 | 2 | 8GB | General Purpose | ~$70 |
| Production | Standard_D4s_v3 | 4 | 16GB | General Purpose | ~$140 |

### SQL Server VMs

| Environment | SKU | vCPUs | RAM | Type | $/Month (per VM) |
|-------------|-----|-------|-----|------|------------------|
| Development | Standard_D2s_v3 | 2 | 8GB | General Purpose | ~$200 |
| Staging | Standard_E4s_v3 | 4 | 32GB | Memory Optimized | ~$300 |
| Production | Standard_E8s_v3 | 8 | 64GB | Memory Optimized | ~$600 |

### Active Directory VMs

| Environment | SKU | vCPUs | RAM | Type | $/Month (per VM) |
|-------------|-----|-------|-----|------|------------------|
| Development | Standard_B2s | 2 | 4GB | Burstable | ~$30 |
| Staging | Standard_D2s_v3 | 2 | 8GB | General Purpose | ~$70 |
| Production | Standard_D2s_v3 | 2 | 8GB | General Purpose | ~$70 |

## Resource Count by Environment

| Resource Type | Dev (Each Region) | Staging (Each Region) | Prod (Each Region) |
|---------------|-------------------|----------------------|-------------------|
| Web VMs | 3 | 3 | 3 |
| Business VMs | 3 | 3 | 3 |
| SQL VMs | 2 | 2 | 2 |
| AD VMs | 2 | 2 | 2 |
| Load Balancers | 3 | 3 | 3 |
| Azure Bastion | 1 | 1 | 1 |
| **Total VMs per Region** | **10** | **10** | **10** |
| **Total VMs (Both Regions)** | **20** | **20** | **20** |

## Cost Breakdown by Environment

### Development (~$700/month)

| Component | Count | Cost/Month |
|-----------|-------|------------|
| Web VMs (B2s) | 6 | $180 |
| Business VMs (B2s) | 6 | $180 |
| SQL VMs (D2s_v3) | 4 | $200 |
| AD VMs (B2s) | 4 | $120 |
| Azure Bastion | 2 | $100 |
| Load Balancers | 6 | $50 |
| Storage & Network | - | $70 |
| **Total** | - | **~$900** |

**Savings Opportunities:**
- Auto-shutdown (16 hours/day): **Save 67% = $600/month**
- Spot instances: **Save additional 50%**
- **Realistic Cost with Auto-Shutdown: ~$300-400/month**

### Staging (~$2,380/month)

| Component | Count | Cost/Month |
|-----------|-------|------------|
| Web VMs (D2s_v3) | 6 | $420 |
| Business VMs (D2s_v3) | 6 | $420 |
| SQL VMs (E4s_v3) | 4 | $1,200 |
| AD VMs (D2s_v3) | 4 | $280 |
| Azure Bastion | 2 | $280 |
| Load Balancers | 6 | $100 |
| Storage & Network | - | $180 |
| **Total** | - | **~$2,880** |

**Savings Opportunities:**
- Weekend shutdown: **Save 30% = $860/month**
- **Realistic Cost: ~$2,000/month**

### Production (~$4,330/month)

| Component | Count | Cost/Month |
|-----------|-------|------------|
| Web VMs (D4s_v3) | 6 | $840 |
| Business VMs (D4s_v3) | 6 | $840 |
| SQL VMs (E8s_v3) | 4 | $2,400 |
| AD VMs (D2s_v3) | 4 | $280 |
| Azure Bastion | 2 | $280 |
| Load Balancers | 6 | $150 |
| Storage & Network | - | $200 |
| **Total** | - | **~$4,990/month** |

**Savings Opportunities:**
- Reserved Instances (3-year): **Save 50% = $2,500/month**
- Azure Hybrid Benefit: **Save 40% = $2,000/month**
- Combined Savings: **Save up to 70% = $3,500/month**
- **Optimized Cost: ~$1,500-2,000/month**

## Network Architecture by Environment

### Development

```
Region: East US (Both Primary and Secondary)
├── Primary VNet: 10.10.0.0/16
│   ├── Web Subnet: 10.10.1.0/24
│   ├── Business Subnet: 10.10.2.0/24
│   ├── Data Subnet: 10.10.3.0/24
│   ├── Bastion Subnet: 10.10.4.0/26
│   └── AD Subnet: 10.10.5.0/24
└── Secondary VNet: 10.11.0.0/16
    ├── Web Subnet: 10.11.1.0/24
    ├── Business Subnet: 10.11.2.0/24
    ├── Data Subnet: 10.11.3.0/24
    ├── Bastion Subnet: 10.11.4.0/26
    └── AD Subnet: 10.11.5.0/24
```

### Staging

```
Primary Region: East US | Secondary Region: Central US
├── Primary VNet: 10.20.0.0/16
│   ├── Web Subnet: 10.20.1.0/24
│   ├── Business Subnet: 10.20.2.0/24
│   ├── Data Subnet: 10.20.3.0/24
│   ├── Bastion Subnet: 10.20.4.0/26
│   └── AD Subnet: 10.20.5.0/24
└── Secondary VNet: 10.21.0.0/16
    ├── Web Subnet: 10.21.1.0/24
    ├── Business Subnet: 10.21.2.0/24
    ├── Data Subnet: 10.21.3.0/24
    ├── Bastion Subnet: 10.21.4.0/26
    └── AD Subnet: 10.21.5.0/24
```

### Production

```
Primary Region: East US | Secondary Region: West US
├── Primary VNet: 10.0.0.0/16
│   ├── Web Subnet: 10.0.1.0/24
│   ├── Business Subnet: 10.0.2.0/24
│   ├── Data Subnet: 10.0.3.0/24
│   ├── Bastion Subnet: 10.0.4.0/26
│   └── AD Subnet: 10.0.5.0/24
└── Secondary VNet: 10.1.0.0/16
    ├── Web Subnet: 10.1.1.0/24
    ├── Business Subnet: 10.1.2.0/24
    ├── Data Subnet: 10.1.3.0/24
    ├── Bastion Subnet: 10.1.4.0/26
    └── AD Subnet: 10.1.5.0/24
```

## Tags by Environment

### Development
```hcl
tags = {
  Environment       = "Development"
  ManagedBy         = "Terraform"
  Project           = "Multi-Region HA Architecture"
  CostCenter        = "IT-Dev"
  AutoShutdown      = "Yes"
  Owner             = "dev-team@company.com"
}
```

### Staging
```hcl
tags = {
  Environment       = "Staging"
  ManagedBy         = "Terraform"
  Project           = "Multi-Region HA Architecture"
  CostCenter        = "IT-Staging"
  AutoShutdown      = "Weekends"
  Owner             = "qa-team@company.com"
  ProdMirror        = "Yes"
}
```

### Production
```hcl
tags = {
  Environment       = "Production"
  ManagedBy         = "Terraform"
  Project           = "Multi-Region HA Architecture"
  CostCenter        = "IT-Production"
  BusinessUnit      = "Enterprise IT"
  Compliance        = "SOC2,HIPAA"
  BackupPolicy      = "Daily"
  DisasterRecovery  = "Critical"
  SLA               = "99.95"
  Owner             = "platform-team@company.com"
  MaintenanceWindow = "Sunday 02:00-06:00 UTC"
  DataClassification = "Confidential"
}
```

## Use Cases by Environment

### Development Environment

**Best For:**
- Feature development
- Bug fixes
- Unit testing
- Integration testing
- Developer experimentation
- CI/CD pipeline testing

**Characteristics:**
- Fast spin-up/down
- Low cost
- Single region (no true HA)
- Can use test data
- Frequent changes

### Staging Environment

**Best For:**
- Pre-production validation
- Performance testing
- Load testing
- Security testing
- Disaster recovery testing
- User acceptance testing (UAT)
- Training environment

**Characteristics:**
- Mirrors production
- Multi-region HA
- Production-like data (sanitized)
- Change validation
- Deployment rehearsals

### Production Environment

**Best For:**
- Live customer traffic
- Production workloads
- Mission-critical applications
- 24/7 availability requirements
- Compliance requirements

**Characteristics:**
- Maximum performance
- True multi-region HA
- Enhanced security
- Full monitoring
- Backup and DR
- Change control process

## Quick Deployment Commands

### Deploy Development

```bash
# Set credentials
$env:TF_VAR_admin_password = "DevPassword123!"
$env:TF_VAR_sql_admin_password = "DevSQLPassword123!"

# Deploy
terraform init
terraform apply -var-file="terraform.tfvars.dev"

# Auto-shutdown (optional)
# Configure via Azure Portal: Automation → Auto-shutdown
```

### Deploy Staging

```bash
# Set credentials
$env:TF_VAR_admin_password = "StagingPassword123!"
$env:TF_VAR_sql_admin_password = "StagingSQLPassword123!"

# Deploy
terraform init
terraform apply -var-file="terraform.tfvars.staging"
```

### Deploy Production

```bash
# Set credentials from Key Vault
$env:TF_VAR_admin_password = $(az keyvault secret show --name admin-password --vault-name prod-kv --query value -o tsv)
$env:TF_VAR_sql_admin_password = $(az keyvault secret show --name sql-password --vault-name prod-kv --query value -o tsv)

# Deploy with approval
terraform init
terraform plan -var-file="terraform.tfvars.prod" -out=prod.tfplan
# Review and get approval
terraform apply prod.tfplan
```

## Migration Path

### Development → Staging

```bash
# 1. Validate in development
terraform workspace select dev
terraform apply -var-file="terraform.tfvars.dev"

# 2. Test thoroughly

# 3. Promote to staging
terraform workspace select staging
terraform apply -var-file="terraform.tfvars.staging"
```

### Staging → Production

```bash
# 1. Full testing in staging
terraform workspace select staging
terraform apply -var-file="terraform.tfvars.staging"

# 2. Get change approval

# 3. Deploy during maintenance window
terraform workspace select prod
terraform apply -var-file="terraform.tfvars.prod"

# 4. Validate production deployment

# 5. Monitor for 24 hours
```

## Environment Selection Guide

**Choose Development if:**
- ✅ Doing active development
- ✅ Need quick iterations
- ✅ Cost is primary concern
- ✅ Don't need HA
- ✅ Using test data only

**Choose Staging if:**
- ✅ Testing before production
- ✅ Need production-like environment
- ✅ Validating DR procedures
- ✅ Performance/load testing
- ✅ UAT and training

**Choose Production if:**
- ✅ Serving live traffic
- ✅ Need 99.95% SLA
- ✅ Compliance requirements
- ✅ Mission-critical workload
- ✅ 24/7 availability required

---

**For detailed usage instructions, see [ENVIRONMENTS.md](ENVIRONMENTS.md)**

