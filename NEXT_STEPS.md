# Next Steps - Post-Deployment Configuration Guide

## 🎯 Overview

Your Azure multi-region infrastructure has been successfully deployed with **125 resources**. The infrastructure is ready, but you need to configure the application layer and high-availability features.

**Deployment Status:** ✅ COMPLETE  
**Total Resources:** 125  
**Regions:** Primary (East US) + Secondary (West US 2)

---

## 📋 Configuration Checklist

### Phase 1: Active Directory Configuration (Priority: HIGH)
- [ ] Configure first domain controller (Primary DC-1)
- [ ] Configure additional domain controllers (Primary DC-2, Secondary DC-1, Secondary DC-2)
- [ ] Verify AD replication between regions
- [ ] Join all VMs to the domain

### Phase 2: SQL Server Always On (Priority: HIGH)
- [ ] Join SQL VMs to domain
- [ ] Install Windows Failover Clustering
- [ ] Create SQL clusters (Primary and Secondary)
- [ ] Configure Cloud Witness
- [ ] Enable SQL Always On
- [ ] Create Availability Groups
- [ ] Configure asynchronous replication between regions
- [ ] Configure SQL listeners

### Phase 3: Application Deployment (Priority: MEDIUM)
- [ ] Join Web/Business tier VMs to domain
- [ ] Install IIS on web tier VMs
- [ ] Deploy application code
- [ ] Configure application connection strings
- [ ] Test application connectivity

### Phase 4: Testing & Validation (Priority: MEDIUM)
- [ ] Test Traffic Manager failover
- [ ] Test SQL failover within region
- [ ] Test SQL failover to secondary region
- [ ] Validate data replication
- [ ] Performance testing

---

## 🔧 Phase 1: Active Directory Configuration

### Step 1.1: Configure First Domain Controller

**Connect to:** `ha-multiregion-dev-primary-dc-1` via Azure Bastion

**Bastion FQDN:** `bst-02b2a30c-53a6-47f3-ad9d-c91600f1e78f.bastion.azure.com`

**On the VM, run:**

```powershell
# Install AD DS and DNS
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
Install-WindowsFeature -Name DNS -IncludeManagementTools

# Configure the first domain controller
$SafeModePassword = ConvertTo-SecureString "DevDSRMP@ssw0rd123!" -AsPlainText -Force

Install-ADDSForest `
    -DomainName "dev.contoso.local" `
    -DomainNetbiosName "DEV" `
    -ForestMode "Win2012R2" `
    -DomainMode "Win2012R2" `
    -SafeModeAdministratorPassword $SafeModePassword `
    -InstallDns `
    -Force

# VM will restart automatically
```

**Wait 5-10 minutes** for the domain controller to be fully configured.

### Step 1.2: Configure Additional Domain Controllers

**Connect to each remaining DC via Bastion:**
- `ha-multiregion-dev-primary-dc-2`
- `ha-multiregion-dev-secondary-dc-1`
- `ha-multiregion-dev-secondary-dc-2`

**On each VM, run:**

```powershell
# Join to domain first
$domain = "dev.contoso.local"
$password = "DevP@ssw0rd123!Complex" | ConvertTo-SecureString -AsPlainText -Force
$username = "$domain\azureadmin"
$credential = New-Object System.Management.Automation.PSCredential($username, $password)

Add-Computer -DomainName $domain -Credential $credential -Restart -Force

# After restart, install AD DS
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

# Promote to domain controller
$SafeModePassword = ConvertTo-SecureString "DevDSRMP@ssw0rd123!" -AsPlainText -Force
$DomainCredential = Get-Credential -UserName "dev\azureadmin" -Message "Enter domain admin password"

Install-ADDSDomainController `
    -DomainName "dev.contoso.local" `
    -SafeModeAdministratorPassword $SafeModePassword `
    -Credential $DomainCredential `
    -InstallDns `
    -Force

# VM will restart automatically
```

### Step 1.3: Verify AD Replication

**On any domain controller:**

```powershell
# Check replication status
Get-ADReplicationPartnerMetadata -Target "dev.contoso.local"

# Verify all DCs are online
Get-ADDomainController -Filter * | Select-Object Name, Site, IPv4Address, IsGlobalCatalog
```

---

## 🗄️ Phase 2: SQL Server Always On Configuration

### Step 2.1: Join SQL VMs to Domain

**Connect to each SQL VM via Azure Bastion:**

**Primary Region:**
- `ha-multiregion-dev-primary-sql-1`
- `ha-multiregion-dev-primary-sql-2`

**Secondary Region:**
- `ha-multiregion-dev-secondary-sql-1`
- `ha-multiregion-dev-secondary-sql-2`

**On each SQL VM:**

```powershell
$domain = "dev.contoso.local"
$password = "DevP@ssw0rd123!Complex" | ConvertTo-SecureString -AsPlainText -Force
$username = "$domain\azureadmin"
$credential = New-Object System.Management.Automation.PSCredential($username, $password)

Add-Computer -DomainName $domain -Credential $credential -Restart -Force
```

### Step 2.2: Install Windows Failover Clustering

**On each SQL VM after domain join:**

```powershell
Install-WindowsFeature -Name Failover-Clustering -IncludeManagementTools
Restart-Computer
```

### Step 2.3: Get Cloud Witness Storage Account Details

**From your terminal, get the storage account name:**

```powershell
terraform output cloud_witness_storage_account
# Output: sqlwitness8a543y
```

**Get the storage account key:**

```powershell
az storage account keys list --resource-group ha-multiregion-dev-primary-rg --name sqlwitness8a543y --query "[0].value" -o tsv
```

### Step 2.4: Create Primary Region SQL Cluster

**Connect to:** `ha-multiregion-dev-primary-sql-1` via Bastion

**Run:**

```powershell
# Verify cluster prerequisites
Test-Cluster -Node "ha-multiregion-dev-primary-sql-1", "ha-multiregion-dev-primary-sql-2"

# Create cluster (use an available IP in the data subnet, e.g., 10.10.3.10)
New-Cluster -Name "PrimarySQLCluster" `
    -Node "ha-multiregion-dev-primary-sql-1", "ha-multiregion-dev-primary-sql-2" `
    -StaticAddress "10.10.3.10" `
    -NoStorage

# Configure Cloud Witness
$StorageAccountName = "sqlwitness8a543y"
$StorageAccountKey = "YOUR_STORAGE_KEY_FROM_STEP_2.3"

Set-ClusterQuorum -CloudWitness `
    -AccountName $StorageAccountName `
    -AccessKey $StorageAccountKey

# Verify cluster
Get-Cluster
Get-ClusterNode
```

### Step 2.5: Create Secondary Region SQL Cluster

**Connect to:** `ha-multiregion-dev-secondary-sql-1` via Bastion

**Run:**

```powershell
# Verify cluster prerequisites
Test-Cluster -Node "ha-multiregion-dev-secondary-sql-1", "ha-multiregion-dev-secondary-sql-2"

# Create cluster (use an available IP in the data subnet, e.g., 10.11.3.10)
New-Cluster -Name "SecondarySQLCluster" `
    -Node "ha-multiregion-dev-secondary-sql-1", "ha-multiregion-dev-secondary-sql-2" `
    -StaticAddress "10.11.3.10" `
    -NoStorage

# Configure Cloud Witness (same storage account)
$StorageAccountName = "sqlwitness8a543y"
$StorageAccountKey = "YOUR_STORAGE_KEY_FROM_STEP_2.3"

Set-ClusterQuorum -CloudWitness `
    -AccountName $StorageAccountName `
    -AccessKey $StorageAccountKey

# Verify cluster
Get-Cluster
Get-ClusterNode
```

### Step 2.6: Enable SQL Always On

**On ALL 4 SQL VMs:**

```powershell
# Enable Always On
Import-Module SqlServer
Enable-SqlAlwaysOn -ServerInstance "localhost" -Force

# Restart SQL Server service
Restart-Service MSSQLSERVER

# Verify Always On is enabled
Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQLServer\AlwaysOn\AvailabilityGroups" -Name "IsEnabled"
```

### Step 2.7: Create Availability Group (Primary Region)

**Using SQL Server Management Studio (SSMS) on `ha-multiregion-dev-primary-sql-1`:**

1. **Connect to:** `ha-multiregion-dev-primary-sql-1`

2. **Right-click:** `Always On High Availability` → `New Availability Group Wizard`

3. **Configuration:**
   - **Availability Group Name:** `MyAppAG`
   - **Databases:** Select databases (must be in FULL recovery model)
   - **Replicas:**
     - `ha-multiregion-dev-primary-sql-1` - Primary, Synchronous, Automatic Failover
     - `ha-multiregion-dev-primary-sql-2` - Secondary, Synchronous, Automatic Failover
   - **Listener:**
     - **Name:** `MyAppListener`
     - **Port:** `1433`
     - **IP:** Get from Terraform outputs (internal load balancer IP)

**Or use PowerShell:**

```powershell
# Create endpoint on both primary SQL VMs
$endpoint = New-SqlHadrEndpoint AlwaysOnEndpoint `
    -Port 5022 `
    -Path "SQLSERVER:\SQL\ha-multiregion-dev-primary-sql-1\Default"
Set-SqlHadrEndpoint -InputObject $endpoint -State "Started"

# Create availability group
New-SqlAvailabilityGroup `
    -Name "MyAppAG" `
    -Path "SQLSERVER:\SQL\ha-multiregion-dev-primary-sql-1\Default" `
    -AvailabilityReplica @(
        @{
            Name = "ha-multiregion-dev-primary-sql-1"
            ConnectionModeInPrimaryRole = "AllowAllConnections"
            ConnectionModeInSecondaryRole = "AllowAllConnections"
            FailoverMode = "Automatic"
            AvailabilityMode = "SynchronousCommit"
            BackupPriority = 50
            EndpointUrl = "TCP://ha-multiregion-dev-primary-sql-1.dev.contoso.local:5022"
        },
        @{
            Name = "ha-multiregion-dev-primary-sql-2"
            ConnectionModeInPrimaryRole = "AllowAllConnections"
            ConnectionModeInSecondaryRole = "AllowAllConnections"
            FailoverMode = "Automatic"
            AvailabilityMode = "SynchronousCommit"
            BackupPriority = 50
            EndpointUrl = "TCP://ha-multiregion-dev-primary-sql-2.dev.contoso.local:5022"
        }
    ) `
    -Database @("YourDatabaseName")
```

### Step 2.8: Add Secondary Region (Asynchronous Replication) ⚠️ CRITICAL

**This is the key step for multi-region disaster recovery!**

**On `ha-multiregion-dev-primary-sql-1` in SSMS or PowerShell:**

```sql
-- Add secondary region SQL VMs as asynchronous replicas
ALTER AVAILABILITY GROUP [MyAppAG]
ADD REPLICA ON N'ha-multiregion-dev-secondary-sql-1' WITH (
    ENDPOINT_URL = N'TCP://ha-multiregion-dev-secondary-sql-1.dev.contoso.local:5022',
    AVAILABILITY_MODE = ASYNCHRONOUS_COMMIT,  -- ← ASYNCHRONOUS for cross-region
    FAILOVER_MODE = MANUAL,
    SECONDARY_ROLE(ALLOW_CONNECTIONS = ALL),
    SEEDING_MODE = AUTOMATIC
);

ALTER AVAILABILITY GROUP [MyAppAG]
ADD REPLICA ON N'ha-multiregion-dev-secondary-sql-2' WITH (
    ENDPOINT_URL = N'TCP://ha-multiregion-dev-secondary-sql-2.dev.contoso.local:5022',
    AVAILABILITY_MODE = ASYNCHRONOUS_COMMIT,  -- ← ASYNCHRONOUS for cross-region
    FAILOVER_MODE = MANUAL,
    SECONDARY_ROLE(ALLOW_CONNECTIONS = ALL),
    SEEDING_MODE = AUTOMATIC
);

-- Verify configuration
SELECT 
    ar.replica_server_name,
    ar.availability_mode_desc,
    ar.failover_mode_desc,
    ars.synchronization_health_desc,
    ars.role_desc
FROM sys.availability_replicas ar
JOIN sys.dm_hadr_availability_replica_states ars 
    ON ar.replica_id = ars.replica_id
WHERE ar.group_id = (SELECT group_id FROM sys.availability_groups WHERE name = 'MyAppAG');
```

**Expected Result:**
- Primary region: `SYNCHRONOUS_COMMIT`
- Secondary region: `ASYNCHRONOUS_COMMIT` ✅

### Step 2.9: Configure SQL Listener IP in Load Balancer

**Get the internal load balancer IP from Terraform:**

```powershell
# Get SQL load balancer frontend IP
az network lb frontend-ip show `
    --resource-group ha-multiregion-dev-primary-rg `
    --lb-name ha-multiregion-dev-primary-sql-lb `
    --name sql-frontend `
    --query "privateIpAddress" -o tsv
```

**On the primary SQL cluster node:**

```powershell
# Configure listener to use load balancer IP
$ClusterNetworkName = "Cluster Network 1"
$IPResourceName = "MyAppListener_IP"
$ILBIP = "10.10.3.4"  # Internal LB IP from above

Get-ClusterResource $IPResourceName | Set-ClusterParameter -Name Address -Value $ILBIP
Get-ClusterResource $IPResourceName | Set-ClusterParameter -Name ProbePort -Value 59999
Get-ClusterResource $IPResourceName | Set-ClusterParameter -Name SubnetMask -Value "255.255.255.0"
Get-ClusterResource $IPResourceName | Set-ClusterParameter -Name Network -Value $ClusterNetworkName
Get-ClusterResource $IPResourceName | Set-ClusterParameter -Name EnableDhcp -Value 0

Stop-ClusterResource $IPResourceName
Start-ClusterResource $IPResourceName
```

---

## 🌐 Phase 3: Application Deployment

### Step 3.1: Join Web/Business Tier VMs to Domain

**Connect to each VM via Bastion:**

**Web Tier:**
- `ha-multiregion-dev-primary-web-1`
- `ha-multiregion-dev-secondary-web-1`

**Business Tier:**
- `ha-multiregion-dev-primary-business-1`
- `ha-multiregion-dev-secondary-business-1`

**On each VM:**

```powershell
$domain = "dev.contoso.local"
$password = "DevP@ssw0rd123!Complex" | ConvertTo-SecureString -AsPlainText -Force
$username = "$domain\azureadmin"
$credential = New-Object System.Management.Automation.PSCredential($username, $password)

Add-Computer -DomainName $domain -Credential $credential -Restart -Force
```

### Step 3.2: Install IIS on Web Tier VMs

**On each web tier VM:**

```powershell
Install-WindowsFeature -Name Web-Server -IncludeManagementTools
Install-WindowsFeature -Name Web-Mgmt-Console
Install-WindowsFeature -Name Web-Asp-Net45
Install-WindowsFeature -Name Web-Net-Ext45
```

### Step 3.3: Deploy Application

1. **Copy application files** to web tier VMs
2. **Configure connection strings** to use SQL listener: `MyAppListener.dev.contoso.local`
3. **Test application** connectivity

---

## ✅ Phase 4: Testing & Validation

### Test 1: Traffic Manager Failover

```powershell
# Test primary region
nslookup ha-multiregion-dev-tm.trafficmanager.net

# Simulate primary region failure (disable endpoint in Azure Portal)
# Verify traffic routes to secondary region
```

### Test 2: SQL Failover (Within Region)

```powershell
# On primary SQL cluster
Move-ClusterGroup "MyAppAG" -Node "ha-multiregion-dev-primary-sql-2"

# Verify application connectivity
```

### Test 3: SQL Failover (Cross-Region)

```sql
-- On primary SQL
ALTER AVAILABILITY GROUP [MyAppAG] FAILOVER;
```

### Test 4: Validate Data Replication

```sql
-- On secondary region SQL
SELECT * FROM sys.dm_hadr_database_replica_states
WHERE is_local = 1;
```

---

## 📊 Key Information Reference

### Connection Details

**Traffic Manager:**
- FQDN: `ha-multiregion-dev-tm.trafficmanager.net`

**Primary Region (East US):**
- Web LB IP: `172.172.136.76`
- Bastion: `bst-02b2a30c-53a6-47f3-ad9d-c91600f1e78f.bastion.azure.com`
- Resource Group: `ha-multiregion-dev-primary-rg`

**Secondary Region (West US 2):**
- Web LB IP: `4.154.170.118`
- Bastion: `bst-92e31e0a-4343-4e14-a926-2f9cb4619458.bastion.azure.com`
- Resource Group: `ha-multiregion-dev-secondary-rg`

**Cloud Witness:**
- Storage Account: `sqlwitness8a543y`

### VM Names

**Active Directory:**
- Primary: `ha-multiregion-dev-primary-dc-1`, `ha-multiregion-dev-primary-dc-2`
- Secondary: `ha-multiregion-dev-secondary-dc-1`, `ha-multiregion-dev-secondary-dc-2`

**SQL Server:**
- Primary: `ha-multiregion-dev-primary-sql-1`, `ha-multiregion-dev-primary-sql-2`
- Secondary: `ha-multiregion-dev-secondary-sql-1`, `ha-multiregion-dev-secondary-sql-2`

**Web Tier:**
- Primary: `ha-multiregion-dev-primary-web-1`
- Secondary: `ha-multiregion-dev-secondary-web-1`

**Business Tier:**
- Primary: `ha-multiregion-dev-primary-business-1`
- Secondary: `ha-multiregion-dev-secondary-business-1`

---

## 📚 Additional Resources

- **SQL Configuration Guide:** See `SQL_CONFIGURATION_GUIDE.md` for detailed SQL Always On setup
- **Deployment Guide:** See `DEPLOYMENT_GUIDE.md` for architecture details
- **Architecture:** See `ARCHITECTURE.md` for design decisions

---

## ⚠️ Important Notes

1. **Domain Configuration:** The domain name `dev.contoso.local` is used in examples. Adjust if you're using a different domain.

2. **Passwords:** 
   - Admin password: `DevP@ssw0rd123!Complex`
   - DSRM password: `DevDSRMP@ssw0rd123!`
   - SQL password: `SQLDevP@ssw0rd123!`

3. **Asynchronous Replication:** This is configured **manually** after deployment. It's not automated by Terraform.

4. **Network Connectivity:** Ensure VNet peering is working before configuring cross-region SQL replication.

5. **Firewall Rules:** NSG rules are pre-configured, but verify they allow:
   - SQL: Port 1433
   - Always On Endpoint: Port 5022
   - Cluster: Port 3343

---

## 🆘 Troubleshooting

### AD Replication Issues

```powershell
# Force replication
Repadmin /syncall /AdeP

# Check replication status
Get-ADReplicationFailure -Target "dev.contoso.local"
```

### SQL Always On Issues

```powershell
# Check endpoint status
Get-SqlHadrEndpoint

# Check availability group status
Get-SqlAvailabilityGroup
Get-SqlAvailabilityReplica
```

### Network Connectivity

```powershell
# Test connectivity between regions
Test-NetConnection -ComputerName "10.11.3.4" -Port 5022
```

---

**Ready to begin? Start with Phase 1: Active Directory Configuration!**

