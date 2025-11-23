# Azure Multi-Region High Availability Architecture - Terraform Module

This Terraform module provisions a highly available, multi-region Azure architecture with SQL Server Always On, Active Directory, and multi-tier application infrastructure.

## Architecture Overview

This module deploys the following components:

### Global Resources
- **Azure Traffic Manager** - Global load balancing and failover
- **Cloud Witness Storage Account** - Cluster witness for SQL Always On

### Per-Region Resources (Primary & Secondary)

#### Networking
- Virtual Network with multiple subnets:
  - Web Tier Subnet
  - Business Tier Subnet
  - Data Tier Subnet
  - Azure Bastion Subnet
  - Active Directory Subnet
- Network Security Groups (NSGs) for each tier
- VNet Peering between regions

#### Compute
- **Web Tier**: 3 Windows VMs with load balancer
- **Business Tier**: 3 Windows VMs with load balancer
- **SQL Always On**: 2 SQL Server VMs with internal load balancer
- **Active Directory**: 2 Domain Controller VMs
- **Azure Bastion**: Secure RDP/SSH access

#### Load Balancing
- Public load balancers for web tier
- Internal load balancers for business and data tiers
- Traffic Manager for global routing

## Prerequisites

1. **Azure Subscription** with appropriate permissions
2. **Terraform** >= 1.0 installed
3. **Azure CLI** installed and authenticated

## Quick Start

### 1. Clone or Download This Module

```bash
cd azure-ha-architecture
```

### 2. Choose Your Environment

This module includes pre-configured settings for three environments:

| Environment | File | Purpose | Cost/Month |
|-------------|------|---------|------------|
| **Development** | `terraform.tfvars.dev` | Cost-optimized dev/test | ~$600-800 |
| **Staging** | `terraform.tfvars.staging` | Pre-production testing | ~$2,000-2,500 |
| **Production** | `terraform.tfvars.prod` | Full HA production | ~$3,800-4,500 |

📖 See [ENVIRONMENTS.md](ENVIRONMENTS.md) for detailed comparison and usage instructions.

### 3. Configure Variables

**Option A: Use pre-configured environment file (Recommended)**

```bash
# Deploy to development
terraform apply -var-file="terraform.tfvars.dev"

# Deploy to staging
terraform apply -var-file="terraform.tfvars.staging"

# Deploy to production
terraform apply -var-file="terraform.tfvars.prod"
```

**Option B: Create custom configuration**

Copy the example variables file and customize it:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your desired configuration:
- Azure regions
- Network address spaces
- VM sizes
- Credentials (use secure methods for production)
- Domain name
- Tags

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Review the Deployment Plan

```bash
terraform plan
```

### 5. Deploy the Infrastructure

```bash
terraform apply
```

Type `yes` when prompted to confirm the deployment.

## Configuration Variables

### Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `admin_password` | Admin password for VMs | - |
| `sql_admin_password` | SQL Server SA password | - |

### Optional Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `project_name` | Project name for resource naming | `ha-multiregion` |
| `primary_region` | Primary Azure region | `East US` |
| `secondary_region` | Secondary Azure region | `West US` |
| `web_tier_vm_size` | VM size for web tier | `Standard_D2s_v3` |
| `business_tier_vm_size` | VM size for business tier | `Standard_D2s_v3` |
| `sql_vm_size` | VM size for SQL servers | `Standard_E4s_v3` |
| `ad_vm_size` | VM size for domain controllers | `Standard_D2s_v3` |
| `domain_name` | Active Directory domain name | `contoso.local` |

See `variables.tf` for a complete list of configurable variables.

## Outputs

After successful deployment, Terraform will output:

- **Traffic Manager FQDN** - Global endpoint for your application
- **Load Balancer IPs** - Public IPs for each region
- **Bastion FQDNs** - Endpoints for secure VM access
- **SQL VM Names** - Names of SQL Server instances
- **AD VM Names** - Names of domain controllers
- **Cloud Witness Storage Account** - Storage account for cluster witness

View outputs anytime with:

```bash
terraform output
```

## Post-Deployment Configuration

### 1. Configure Active Directory

1. Connect to the first domain controller via Azure Bastion
2. Promote it to a domain controller for a new forest:
   ```powershell
   Install-ADDSForest -DomainName "contoso.local"
   ```
3. Promote additional domain controllers as replicas
4. Configure replication between regions

### 2. Configure SQL Always On

1. Join SQL VMs to the domain
2. Install Windows Failover Clustering:
   ```powershell
   Install-WindowsFeature -Name Failover-Clustering -IncludeManagementTools
   ```
3. Create Windows Server Failover Cluster
4. Configure SQL Always On Availability Groups
5. Set up asynchronous replication between regions
6. Configure the SQL listener to use the internal load balancer IP

### 3. Deploy Applications

1. Join web and business tier VMs to the domain
2. Install IIS on web tier VMs
3. Deploy your application code
4. Configure application settings to use SQL listener

### 4. Configure Traffic Manager

Traffic Manager is pre-configured with:
- Priority routing (Primary = 1, Secondary = 2)
- Health monitoring on port 80

Update health probe settings as needed for your application.

## Security Best Practices

### Credentials Management

**DO NOT** store passwords in `terraform.tfvars` or commit them to version control!

Use one of these secure methods:

#### Option 1: Environment Variables
```bash
export TF_VAR_admin_password="YourSecurePassword"
export TF_VAR_sql_admin_password="YourSQLPassword"
terraform apply
```

#### Option 2: Azure Key Vault
```bash
# Retrieve from Key Vault
ADMIN_PASS=$(az keyvault secret show --name admin-password --vault-name your-vault --query value -o tsv)
terraform apply -var="admin_password=$ADMIN_PASS"
```

#### Option 3: Terraform Cloud/Enterprise
Store sensitive variables as sensitive workspace variables.

### Network Security

- NSGs are configured with minimum required access
- No direct RDP/SSH access from internet (use Azure Bastion)
- SQL Server uses private connectivity only
- Consider adding Azure Firewall for additional protection

### Additional Recommendations

1. Enable Azure Security Center
2. Configure Azure Monitor and Log Analytics
3. Enable disk encryption for VMs
4. Implement Azure Backup for VMs and SQL databases
5. Configure diagnostic settings for all resources
6. Use Managed Identity where possible
7. Implement Azure Private Link for PaaS services

## Cost Optimization

This architecture can be expensive to run. Consider:

- Using smaller VM SKUs for non-production environments
- Implementing auto-shutdown schedules for dev/test
- Using Azure Reserved Instances for production
- Right-sizing VMs based on actual usage
- Implementing Azure Hybrid Benefit if you have Windows/SQL licenses

## Disaster Recovery

### Failover Process

1. Traffic Manager automatically routes traffic to secondary region if primary fails
2. SQL Always On maintains data synchronization (asynchronous)
3. Manual failover of SQL AG may be required for planned maintenance

### Recovery Objectives

- **RTO (Recovery Time Objective)**: ~5-10 minutes for automatic failover
- **RPO (Recovery Point Objective)**: Minimal data loss (<1 minute) with async replication

## Maintenance

### Updates and Patching

1. Use Azure Update Management for VM patching
2. Schedule maintenance during off-peak hours
3. Update one region at a time for zero-downtime updates

### Scaling

To scale tier VMs:
1. Update `vm_count` in respective module calls in `main.tf`
2. Run `terraform apply`

## Troubleshooting

### Common Issues

1. **Deployment Timeout**
   - Large deployments can take 45-60 minutes
   - Monitor in Azure Portal for specific failures

2. **NSG Rules Blocking Traffic**
   - Verify NSG rules in Azure Portal
   - Check subnet associations

3. **SQL Listener Not Working**
   - Verify load balancer probe is healthy
   - Check SQL AG configuration
   - Ensure proper load balancer rules

4. **Domain Join Failures**
   - Ensure DNS is pointing to domain controllers
   - Verify domain controller promotion completed
   - Check firewall rules for AD traffic

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**WARNING**: This will delete all resources. Ensure you have backups before destroying!

## Module Structure

```
.
├── main.tf                      # Main orchestration
├── variables.tf                 # Input variables
├── outputs.tf                   # Output values
├── terraform.tfvars.example     # Example configuration
├── README.md                    # This file
└── modules/
    ├── networking/              # VNet, subnets, NSGs
    ├── compute/                 # VM resources
    ├── load-balancer/           # Load balancers
    ├── sql-alwayson/            # SQL Server Always On
    ├── active-directory/        # Domain controllers
    └── bastion/                 # Azure Bastion
```

## Support and Contributions

For issues or questions:
1. Check the troubleshooting section above
2. Review Azure documentation for specific services
3. Check Terraform Azure Provider documentation

## License

This module is provided as-is for educational and production use.

## Additional Resources

- [Azure Architecture Center](https://docs.microsoft.com/azure/architecture/)
- [SQL Server Always On Availability Groups](https://docs.microsoft.com/sql/database-engine/availability-groups/)
- [Azure Traffic Manager](https://docs.microsoft.com/azure/traffic-manager/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)

---

**Note**: This is a production-grade architecture. Ensure you understand the costs and security implications before deploying. Always follow your organization's security and compliance requirements.

