# Project Structure

## Directory Tree

```
Azure architectural project/
├── .gitignore                      # Git ignore file for Terraform
├── main.tf                         # Main orchestration file
├── variables.tf                    # Variable definitions
├── outputs.tf                      # Output definitions
├── versions.tf                     # Terraform and provider versions
├── terraform.tfvars.example        # Example configuration file
│
├── README.md                       # Complete documentation
├── QUICK_START.md                  # 5-minute quick start guide
├── DEPLOYMENT_GUIDE.md             # Detailed step-by-step deployment
├── ARCHITECTURE.md                 # Architecture documentation
├── PROJECT_STRUCTURE.md            # This file
│
└── modules/                        # Terraform modules
    ├── networking/                 # Network infrastructure
    │   ├── main.tf                 # VNets, subnets, NSGs, peering
    │   ├── variables.tf            # Network variables
    │   └── outputs.tf              # Network outputs
    │
    ├── compute/                    # General compute resources
    │   ├── main.tf                 # VMs for web/business tiers
    │   ├── variables.tf            # VM variables
    │   └── outputs.tf              # VM outputs
    │
    ├── load-balancer/              # Load balancing
    │   ├── main.tf                 # Public and internal LBs
    │   ├── variables.tf            # LB variables
    │   └── outputs.tf              # LB outputs
    │
    ├── sql-alwayson/               # SQL Server Always On
    │   ├── main.tf                 # SQL VMs, disks, clustering
    │   ├── variables.tf            # SQL variables
    │   └── outputs.tf              # SQL outputs
    │
    ├── active-directory/           # Domain Controllers
    │   ├── main.tf                 # AD VMs, domain setup
    │   ├── variables.tf            # AD variables
    │   └── outputs.tf              # AD outputs
    │
    └── bastion/                    # Azure Bastion
        ├── main.tf                 # Bastion host configuration
        ├── variables.tf            # Bastion variables
        └── outputs.tf              # Bastion outputs
```

## File Descriptions

### Root Level Files

| File | Purpose | Size |
|------|---------|------|
| `main.tf` | Orchestrates all modules, creates resource groups, Traffic Manager, Cloud Witness, and VNet peering | Large |
| `variables.tf` | Defines all configurable parameters with defaults | Medium |
| `outputs.tf` | Exports important values like FQDNs, IPs, and resource names | Small |
| `versions.tf` | Specifies Terraform and provider version requirements | Small |
| `terraform.tfvars.example` | Example configuration with sample values | Small |
| `.gitignore` | Prevents sensitive files from being committed to Git | Small |

### Documentation Files

| File | Purpose | Target Audience |
|------|---------|-----------------|
| `README.md` | Complete reference documentation | All users |
| `QUICK_START.md` | Fast deployment for experienced users | DevOps engineers |
| `DEPLOYMENT_GUIDE.md` | Detailed step-by-step instructions | New users, Operators |
| `ARCHITECTURE.md` | Architecture design and decisions | Architects, Auditors |
| `PROJECT_STRUCTURE.md` | This file - project organization | Developers |

### Module Structure

Each module follows the standard Terraform structure:

- **main.tf**: Resource definitions
- **variables.tf**: Input parameters
- **outputs.tf**: Return values

## Resource Count by Module

| Module | Resources Created | Per Region |
|--------|-------------------|------------|
| networking | VNet, 5 subnets, 4 NSGs, NSG associations | Yes |
| compute | Availability set, 3 VMs, 3 NICs | Yes (2 instances) |
| load-balancer | Public IP, LB, backend pool, probe, rule | Yes (2 instances) |
| sql-alwayson | Availability set, 2 VMs, 2 NICs, 4 disks, LB | Yes |
| active-directory | Availability set, 2 VMs, 2 NICs, 2 disks | Yes |
| bastion | Public IP, Bastion host | Yes |

### Global Resources (in main.tf)

- 2 Resource groups (1 per region)
- 1 Traffic Manager profile with 2 endpoints
- 1 Storage account (Cloud Witness)
- 2 VNet peering connections

## Total Resource Count

### Per Region
- Virtual Network: 1
- Subnets: 5
- NSGs: 4
- VMs: 12 (3 web + 3 business + 2 SQL + 2 AD + 2 Bastion)
- Availability Sets: 5
- Load Balancers: 3 (web, business, SQL)
- Public IPs: 2 (web LB, Bastion)

### Global
- Resource Groups: 2
- Traffic Manager: 1
- Storage Account: 1
- VNet Peerings: 2

### Grand Total
**~80-90 Azure resources** across both regions

## Configuration Flow

```
1. User creates terraform.tfvars
   └─> Overrides defaults in variables.tf

2. User runs terraform init
   └─> Downloads Azure provider
   └─> Initializes modules

3. User runs terraform apply
   └─> main.tf orchestrates deployment
       ├─> Creates resource groups
       ├─> Calls networking module (2x)
       ├─> Calls compute module (4x - web/business per region)
       ├─> Calls load-balancer module (4x)
       ├─> Calls sql-alwayson module (2x)
       ├─> Calls active-directory module (2x)
       ├─> Calls bastion module (2x)
       ├─> Creates VNet peering
       ├─> Creates Traffic Manager
       └─> Creates Cloud Witness

4. Terraform creates resources in Azure
   └─> Tracks state in terraform.tfstate

5. Terraform displays outputs
   └─> User saves important values
```

## Customization Points

### Network Address Spaces
- Primary VNet: Default 10.0.0.0/16
- Secondary VNet: Default 10.1.0.0/16
- All subnets: Configurable in variables

### VM Sizes
- Web Tier: Default Standard_D2s_v3
- Business Tier: Default Standard_D2s_v3
- SQL Tier: Default Standard_E4s_v3
- AD Tier: Default Standard_D2s_v3

### Regions
- Primary: Default East US
- Secondary: Default West US
- Any Azure region pair supported

### Scaling
- VM counts: Configurable per module call
- Disk sizes: Configurable in module code
- SKUs: Configurable via variables

## Dependencies

### Module Dependencies

```
networking (no dependencies)
    ├─> compute (depends on networking.subnet_ids)
    ├─> sql-alwayson (depends on networking.subnet_ids)
    ├─> active-directory (depends on networking.subnet_ids)
    └─> bastion (depends on networking.subnet_ids)

compute
    └─> load-balancer (depends on compute.nic_ids)

sql-alwayson (includes internal LB - no external dependency)
active-directory (no module dependencies)
bastion (no module dependencies)
```

### Deployment Order (Terraform handles automatically)

1. Resource Groups
2. Networking (VNets, Subnets, NSGs)
3. VMs and their dependencies (NICs, Disks)
4. Load Balancers and associations
5. VNet Peering
6. Traffic Manager
7. Storage Account

## State Management

### Local State (Default)
```
terraform.tfstate          # Current state
terraform.tfstate.backup   # Previous state
```

### Remote State (Recommended for Production)

Uncomment backend configuration in `versions.tf`:

```hcl
backend "azurerm" {
  resource_group_name  = "terraform-state-rg"
  storage_account_name = "tfstatexxxxxx"
  container_name       = "tfstate"
  key                  = "multi-region-ha.tfstate"
}
```

## Security Files

### Never Commit These Files!

```
terraform.tfvars           # Contains configuration (may have passwords)
*.tfstate                  # Contains sensitive data and IPs
*.tfstate.backup          # Contains sensitive data
secrets.auto.tfvars       # Automatic secrets file
.terraform/               # Provider binaries and modules
```

All these are included in `.gitignore`

### Safe to Commit

```
*.tf                      # Terraform code
*.md                      # Documentation
terraform.tfvars.example  # Example without real passwords
.gitignore               # Git ignore rules
```

## Extending the Architecture

### Adding a New Module

1. Create directory under `modules/`
2. Add main.tf, variables.tf, outputs.tf
3. Call module from main.tf
4. Add outputs to root outputs.tf

### Adding a New Region

1. Duplicate module calls in main.tf
2. Add new variables for third region
3. Update Traffic Manager with new endpoint
4. Consider data replication complexity

### Adding New Resources

1. Add to appropriate module
2. Or add directly to main.tf for global resources
3. Update variables and outputs as needed

## Testing

### Local Validation

```bash
# Format code
terraform fmt -recursive

# Validate syntax
terraform validate

# Check plan
terraform plan
```

### Staging Environment

1. Create separate terraform.tfvars for staging
2. Use smaller VM SKUs
3. Use same module code for consistency

## Maintenance

### Regular Updates

```bash
# Update provider versions
terraform init -upgrade

# Review changes
terraform plan

# Apply updates
terraform apply
```

### Module Versioning

For production, consider:
1. Tagging module versions in Git
2. Using Terraform Registry
3. Pinning module versions in main.tf

## Best Practices Implemented

✅ Modular design for reusability  
✅ Variables for all configurable values  
✅ Outputs for important information  
✅ Consistent naming conventions  
✅ Resource tagging  
✅ Security groups for network isolation  
✅ Availability sets for HA  
✅ Comprehensive documentation  
✅ Example configuration file  
✅ Git ignore for sensitive files  

## Further Reading

- [Terraform Best Practices](https://www.terraform-best-practices.com/)
- [Azure Terraform Provider Docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure Architecture Center](https://docs.microsoft.com/azure/architecture/)

---

**Document Version**: 1.0  
**Last Updated**: 2024  
**Maintained By**: Infrastructure Team

