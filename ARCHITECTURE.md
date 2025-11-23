# Architecture Documentation

## Overview

This document describes the multi-region high availability architecture deployed by this Terraform module.

## Architecture Diagram

```
                                    ┌─────────────────────┐
                                    │   Internet Traffic  │
                                    └──────────┬──────────┘
                                               │
                                    ┌──────────▼──────────┐
                                    │  Traffic Manager    │
                                    │  (Global Routing)   │
                                    └──────────┬──────────┘
                                               │
                        ┌──────────────────────┴──────────────────────┐
                        │                                              │
            ┌───────────▼──────────┐                      ┌───────────▼──────────┐
            │  PRIMARY REGION      │                      │  SECONDARY REGION    │
            │  (East US)           │◄────Peering─────────►│  (West US)           │
            └──────────────────────┘                      └──────────────────────┘
```

## Regional Architecture (Both Primary and Secondary)

```
┌─────────────────────────────────────────────────────────────────────────┐
│                            Virtual Network (10.x.0.0/16)                 │
│                                                                           │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │  Web Tier Subnet (10.x.1.0/24)                                   │  │
│  │                                                                    │  │
│  │  ┌──────┐     ┌──────┐     ┌──────┐                             │  │
│  │  │ VM 1 │     │ VM 2 │     │ VM 3 │                             │  │
│  │  └──┬───┘     └──┬───┘     └──┬───┘                             │  │
│  │     └───────────┬──────────────┘                                 │  │
│  │                 │                                                  │  │
│  │        ┌────────▼────────┐                                        │  │
│  │        │  Load Balancer   │                                        │  │
│  │        │   (Public IP)    │                                        │  │
│  │        └─────────────────┘                                         │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                                                                           │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │  Business Tier Subnet (10.x.2.0/24)                              │  │
│  │                                                                    │  │
│  │  ┌──────┐     ┌──────┐     ┌──────┐                             │  │
│  │  │ VM 1 │     │ VM 2 │     │ VM 3 │                             │  │
│  │  └──┬───┘     └──┬───┘     └──┬───┘                             │  │
│  │     └───────────┬──────────────┘                                 │  │
│  │                 │                                                  │  │
│  │        ┌────────▼────────┐                                        │  │
│  │        │  Load Balancer   │                                        │  │
│  │        │ (Internal IP)    │                                        │  │
│  │        └─────────────────┘                                         │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                                                                           │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │  Data Tier Subnet (10.x.3.0/24)                                  │  │
│  │                                                                    │  │
│  │  ┌─────────────────┐     ┌─────────────────┐                     │  │
│  │  │  SQL Server 1   │     │  SQL Server 2   │                     │  │
│  │  │  (Always On)    │◄───►│  (Always On)    │                     │  │
│  │  └────────┬────────┘     └────────┬────────┘                     │  │
│  │           └─────────────┬─────────┘                               │  │
│  │                         │                                          │  │
│  │                ┌────────▼────────┐                                │  │
│  │                │  Load Balancer   │                                │  │
│  │                │  (SQL Listener)  │                                │  │
│  │                └─────────────────┘                                 │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                                                                           │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │  Active Directory Subnet (10.x.5.0/24)                           │  │
│  │                                                                    │  │
│  │  ┌─────────────────┐     ┌─────────────────┐                     │  │
│  │  │      DC 1       │◄───►│      DC 2       │                     │  │
│  │  │ (Domain Ctrl)   │     │ (Domain Ctrl)   │                     │  │
│  │  └─────────────────┘     └─────────────────┘                     │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                                                                           │
│  ┌──────────────────────────────────────────────────────────────────┐  │
│  │  Bastion Subnet (10.x.4.0/26)                                    │  │
│  │                                                                    │  │
│  │              ┌─────────────────────┐                              │  │
│  │              │   Azure Bastion     │                              │  │
│  │              │ (Secure RDP/SSH)    │                              │  │
│  │              └─────────────────────┘                              │  │
│  └──────────────────────────────────────────────────────────────────┘  │
│                                                                           │
└───────────────────────────────────────────────────────────────────────┘
```

## Components

### Global Components

#### Traffic Manager
- **Type**: Priority routing
- **Purpose**: Global load balancing and failover
- **Health Monitoring**: HTTP probe on port 80
- **Endpoints**:
  - Primary: Priority 1
  - Secondary: Priority 2

#### Cloud Witness
- **Type**: Azure Storage Account (LRS)
- **Location**: Primary region
- **Purpose**: Cluster quorum for SQL Always On

### Per-Region Components

#### Networking

**Virtual Network**
- **Primary**: 10.0.0.0/16
- **Secondary**: 10.1.0.0/16
- **Peering**: Enabled between regions

**Subnets**
- Web Tier: /24 (254 addresses)
- Business Tier: /24 (254 addresses)
- Data Tier: /24 (254 addresses)
- Bastion: /26 (62 addresses)
- Active Directory: /24 (254 addresses)

**Network Security Groups**
- Web NSG: Allows HTTP (80), HTTPS (443)
- Business NSG: Allows 8080 from VNet
- Data NSG: Allows SQL (1433), HA (5022), Cluster (3343) from VNet
- AD NSG: Allows DNS, Kerberos, LDAP, AD replication from VNet

#### Compute

**Web Tier**
- **Count**: 3 VMs per region
- **Size**: Standard_D2s_v3 (2 vCPU, 8GB RAM)
- **OS**: Windows Server 2022 Datacenter
- **Availability**: Availability Set (2 fault domains, 5 update domains)
- **Load Balancer**: Public, Standard SKU

**Business Tier**
- **Count**: 3 VMs per region
- **Size**: Standard_D2s_v3 (2 vCPU, 8GB RAM)
- **OS**: Windows Server 2022 Datacenter
- **Availability**: Availability Set (2 fault domains, 5 update domains)
- **Load Balancer**: Internal, Standard SKU

**Data Tier (SQL Always On)**
- **Count**: 2 VMs per region
- **Size**: Standard_E4s_v3 (4 vCPU, 32GB RAM)
- **OS**: Windows Server 2022 with SQL Server 2022 Enterprise
- **Availability**: Availability Set (2 fault domains, 5 update domains)
- **Storage**:
  - OS Disk: Premium SSD (128GB)
  - Data Disk: Premium SSD (512GB)
  - Log Disk: Premium SSD (256GB)
- **Load Balancer**: Internal, Standard SKU (for listener)
- **Replication**:
  - Within region: Synchronous
  - Between regions: Asynchronous

**Active Directory**
- **Count**: 2 DCs per region (4 total)
- **Size**: Standard_D2s_v3 (2 vCPU, 8GB RAM)
- **OS**: Windows Server 2022 Datacenter
- **Availability**: Availability Set (2 fault domains, 5 update domains)
- **Storage**:
  - OS Disk: Premium SSD (128GB)
  - NTDS Disk: Premium SSD (128GB)
- **Static IPs**: Yes (required for DNS)

**Azure Bastion**
- **SKU**: Standard
- **Features**: Native tunneling, IP-based connection
- **Purpose**: Secure RDP/SSH without public IPs on VMs

## Data Flow

### Normal Operations (Primary Active)

1. **User Request**:
   ```
   User → Internet → Traffic Manager → Primary Web LB → Primary Web VMs
   ```

2. **Application Logic**:
   ```
   Primary Web VMs → Primary Business LB → Primary Business VMs
   ```

3. **Database Access**:
   ```
   Primary Business VMs → SQL Listener (Primary LB) → Primary SQL (Primary Replica)
   ```

4. **Data Replication**:
   ```
   Primary SQL → Synchronous → Primary SQL Secondary
   Primary SQL → Asynchronous → Secondary SQL (via VNet Peering)
   ```

### Failover Scenario (Primary Region Failure)

1. **Traffic Manager Detection**:
   - Health probe fails on primary web LB (after 3 consecutive failures)
   - Traffic Manager updates DNS to point to secondary endpoint
   - TTL: 30 seconds

2. **User Request (After Failover)**:
   ```
   User → Internet → Traffic Manager → Secondary Web LB → Secondary Web VMs
   ```

3. **Application Logic**:
   ```
   Secondary Web VMs → Secondary Business LB → Secondary Business VMs
   ```

4. **Database Access**:
   - Manual failover of SQL AG required (or automatic with additional configuration)
   ```
   Secondary Business VMs → SQL Listener (Secondary LB) → Secondary SQL
   ```

## High Availability Features

### Application Tier HA
- **Load Balancers**: Distribute traffic across multiple VMs
- **Availability Sets**: Protect against hardware failures
- **Health Probes**: Automatic detection and removal of unhealthy instances
- **Multiple Regions**: Geographic redundancy

### Database HA
- **SQL Always On Availability Groups**: 
  - Synchronous commit within region (no data loss)
  - Asynchronous commit between regions (minimal data loss)
- **Automatic Failover**: Within region (synchronous replica)
- **Manual Failover**: Between regions (asynchronous replica)
- **Cloud Witness**: Prevents split-brain scenarios

### Network HA
- **VNet Peering**: Redundant connectivity between regions
- **Multiple NSGs**: Defense in depth
- **Azure Bastion**: Redundant in both regions

### Directory Services HA
- **Multiple DCs**: 2 per region (4 total)
- **Multi-region Replication**: Automatic AD replication
- **Static IPs**: DNS stability

## Security Architecture

### Network Security

**Perimeter Security**
- NSGs on all subnets
- No direct internet access to VMs (except via load balancers)
- Azure Bastion for administrative access

**Segmentation**
- Separate subnets for each tier
- NSG rules restrict inter-tier communication
- No direct access to data tier from internet

**Access Control**
- Azure Bastion for RDP/SSH
- No public IPs on individual VMs
- Service endpoints for Azure PaaS (optional)

### Identity and Access

**Active Directory**
- Domain-joined VMs
- Centralized authentication
- Group Policy management

**RBAC**
- Azure RBAC for resource management
- Service accounts with minimum required permissions

### Data Protection

**Encryption**
- Disks: Azure Disk Encryption (optional)
- In-transit: TLS for application traffic
- SQL: TDE (Transparent Data Encryption) recommended

**Backup**
- Azure Backup for VMs (recommended)
- SQL native backups to Azure Storage
- Geo-redundant backup storage

## Disaster Recovery

### RTO (Recovery Time Objective)

| Component | RTO Target | Notes |
|-----------|------------|-------|
| Web Tier | 5 minutes | Automatic via Traffic Manager |
| Business Tier | 5 minutes | Automatic via Traffic Manager |
| SQL Server | 10-15 minutes | Manual AG failover required |
| Active Directory | 0 minutes | Always active in both regions |

### RPO (Recovery Point Objective)

| Component | RPO Target | Notes |
|-----------|------------|-------|
| SQL Server (within region) | 0 seconds | Synchronous replication |
| SQL Server (cross-region) | <5 seconds | Asynchronous replication |
| Active Directory | <15 minutes | AD replication interval |

### DR Procedures

**Planned Failover (Maintenance)**
1. Notify users of maintenance window
2. Manually failover SQL AG to secondary (no data loss)
3. Update Traffic Manager priorities
4. Perform maintenance on primary region
5. Failback when ready

**Unplanned Failover (Disaster)**
1. Traffic Manager automatically redirects web traffic
2. Assess primary region status
3. Manually failover SQL AG (potential data loss with async)
4. Verify application functionality in secondary
5. Plan recovery of primary region

## Scaling Considerations

### Vertical Scaling
- Resize VMs through Azure Portal or Terraform
- Requires VM restart
- Can be done one region at a time for zero downtime

### Horizontal Scaling
- Add more VMs to each tier by updating `vm_count` in module calls
- Update Terraform and apply changes
- New VMs automatically join load balancer pools

### Geographic Scaling
- Add additional regions by duplicating regional modules
- Update Traffic Manager with new endpoints
- Consider data replication complexity

## Monitoring and Operations

### Key Metrics to Monitor

**Application Tier**
- VM CPU, memory, disk
- Load balancer health probe status
- Request count and latency

**Database Tier**
- SQL Server performance counters
- AG synchronization state
- AG failover readiness
- Disk IOPS and latency

**Network**
- NSG flow logs
- VNet peering connectivity
- Traffic Manager endpoint health

**Active Directory**
- Replication status
- Authentication failures
- DNS resolution

### Recommended Tools

- **Azure Monitor**: Metrics and logs
- **Log Analytics**: Centralized logging
- **Application Insights**: Application performance
- **Azure Network Watcher**: Network diagnostics
- **Azure Advisor**: Optimization recommendations

## Cost Optimization

### Strategies

1. **Right-size VMs**: Start with smaller SKUs and scale up as needed
2. **Reserved Instances**: Save 30-70% for predictable workloads
3. **Azure Hybrid Benefit**: Use existing Windows/SQL licenses
4. **Auto-shutdown**: For non-production environments
5. **Disk optimization**: Use Standard SSD where Premium not required

### Cost Breakdown

Largest cost drivers:
1. SQL Server VMs (40-50%)
2. Application VMs (30-40%)
3. Azure Bastion (8-10%)
4. Load Balancers (3-5%)
5. Storage and networking (2-5%)

## Compliance and Governance

### Azure Policy
- Enforce naming conventions
- Require tags
- Restrict VM SKUs
- Enforce encryption

### Resource Tags
- Environment
- Department
- Cost Center
- Owner
- Application

### Audit Logging
- Azure Activity Log
- NSG flow logs
- SQL audit logs
- AD audit logs

## Future Enhancements

### Potential Additions

1. **Azure Front Door**: Replace Traffic Manager for better performance
2. **Application Gateway**: WAF protection for web tier
3. **Azure Firewall**: Centralized network security
4. **Private Endpoints**: Enhanced PaaS security
5. **Azure Key Vault**: Secrets management
6. **Azure DevOps Integration**: CI/CD pipelines
7. **Container Services**: AKS for modern applications
8. **Cosmos DB**: Global database alternative
9. **Azure Site Recovery**: Enhanced DR capabilities
10. **Azure Automation**: Patching and maintenance

---

**Document Version**: 1.0  
**Last Updated**: 2024  
**Maintained By**: Infrastructure Team

