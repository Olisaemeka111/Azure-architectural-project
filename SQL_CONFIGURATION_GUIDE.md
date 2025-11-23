# SQL Server Always On Configuration Guide

## Overview

Terraform deploys the SQL Server infrastructure, but **SQL Always On Availability Groups** (including asynchronous replication between regions) must be configured **after** the VMs are deployed.

## What Terraform Creates

### Per Region (Primary and Secondary)

✅ **2 SQL Server VMs**
- Windows Server 2022 with SQL Server 2022 Enterprise
- Data disk (512GB Premium SSD)
- Log disk (256GB Premium SSD)
- SQL Server VM extension configured

✅ **Internal Load Balancer**
- For SQL Always On Listener
- Health probe on port 59999
- HA Ports rule (all ports)
- Floating IP enabled

✅ **Availability Set**
- 2 fault domains
- 5 update domains

✅ **Network Configuration**
- Private IPs in data subnet
- NSG rules for SQL (1433), HA endpoint (5022), clustering (3343)

## Post-Deployment Configuration Required

### Step 1: Join SQL VMs to Domain (All 4 VMs)

Connect to each SQL VM via Azure Bastion:

```powershell
# Primary Region SQL VMs
ha-multiregion-dev-primary-sql-1
ha-multiregion-dev-primary-sql-2

# Secondary Region SQL VMs
ha-multiregion-dev-secondary-sql-1
ha-multiregion-dev-secondary-sql-2
```

On each VM:

```powershell
$domain = "dev.contoso.local"
$password = "YourAdminPassword" | ConvertTo-SecureString -AsPlainText -Force
$username = "$domain\azureadmin"
$credential = New-Object System.Management.Automation.PSCredential($username, $password)

Add-Computer -DomainName $domain -Credential $credential -Restart -Force
```

### Step 2: Install Windows Failover Clustering

On each SQL VM after domain join:

```powershell
Install-WindowsFeature -Name Failover-Clustering -IncludeManagementTools
Restart-Computer
```

### Step 3: Create Primary Region SQL Cluster

On **primary-sql-1**:

```powershell
# Create cluster (use internal LB IP or available IP in data subnet)
New-Cluster -Name "PrimarySQLCluster" `
    -Node "primary-sql-1", "primary-sql-2" `
    -StaticAddress "10.10.3.10" `
    -NoStorage

# Configure Cloud Witness (get storage account name from Terraform outputs)
Set-ClusterQuorum -CloudWitness `
    -AccountName "witnessStorageAccount" `
    -AccessKey "YourStorageKey"
```

### Step 4: Create Secondary Region SQL Cluster

On **secondary-sql-1**:

```powershell
# Create cluster
New-Cluster -Name "SecondarySQLCluster" `
    -Node "secondary-sql-1", "secondary-sql-2" `
    -StaticAddress "10.11.3.10" `
    -NoStorage

# Configure Cloud Witness
Set-ClusterQuorum -CloudWitness `
    -AccountName "witnessStorageAccount" `
    -AccessKey "YourStorageKey"
```

### Step 5: Enable SQL Always On

On **ALL 4 SQL VMs**:

```powershell
# Enable Always On
Enable-SqlAlwaysOn -ServerInstance "localhost" -Force

# Restart SQL Server service
Restart-Service MSSQLSERVER
```

### Step 6: Create Availability Group (Primary Region)

Using **SQL Server Management Studio** on **primary-sql-1**:

1. Connect to primary-sql-1
2. Right-click **Always On High Availability** → **New Availability Group Wizard**

**Configuration:**

```
Availability Group Name: MyAppAG

Databases:
- Select databases to include (must be in FULL recovery model)

Replicas:
┌─────────────────────┬──────────┬────────────┬──────────────┬─────────────┐
│ Server Instance     │ Role     │ Mode       │ Failover     │ Readable    │
├─────────────────────┼──────────┼────────────┼──────────────┼─────────────┤
│ primary-sql-1       │ Primary  │ Synchronous│ Automatic    │ Yes         │
│ primary-sql-2       │ Secondary│ Synchronous│ Automatic    │ Yes         │
└─────────────────────┴──────────┴────────────┴──────────────┴─────────────┘

Listener:
- Name: MyAppListener
- Port: 1433
- IP: Use internal load balancer frontend IP (from Terraform outputs)
```

### Step 7: Add Secondary Region (Asynchronous Replication)

This is the **CRITICAL STEP** for multi-region DR:

On **primary-sql-1** in SSMS:

```sql
-- 1. Add secondary-sql-1 as async replica
ALTER AVAILABILITY GROUP [MyAppAG]
ADD REPLICA ON N'secondary-sql-1' WITH (
    ENDPOINT_URL = N'TCP://secondary-sql-1.dev.contoso.local:5022',
    AVAILABILITY_MODE = ASYNCHRONOUS_COMMIT,  -- ← ASYNCHRONOUS
    FAILOVER_MODE = MANUAL,
    SECONDARY_ROLE(ALLOW_CONNECTIONS = ALL),
    SEEDING_MODE = AUTOMATIC
);

-- 2. Add secondary-sql-2 as async replica
ALTER AVAILABILITY GROUP [MyAppAG]
ADD REPLICA ON N'secondary-sql-2' WITH (
    ENDPOINT_URL = N'TCP://secondary-sql-2.dev.contoso.local:5022',
    AVAILABILITY_MODE = ASYNCHRONOUS_COMMIT,  -- ← ASYNCHRONOUS
    FAILOVER_MODE = MANUAL,
    SECONDARY_ROLE(ALLOW_CONNECTIONS = ALL),
    SEEDING_MODE = AUTOMATIC
);

-- 3. Verify configuration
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

### Step 8: Configure Listener IP in Load Balancer

On **primary-sql-1**:

```powershell
# Get cluster resources
Get-ClusterResource

# Configure listener to use load balancer IP
$ClusterNetworkName = "Cluster Network 1"
$IPResourceName = "MyAppListener_IP"
$ILBIP = "10.10.3.4"  # Internal LB IP from Terraform outputs

Import-Module FailoverClusters

# Set probe port (must match load balancer health probe)
Get-ClusterResource $IPResourceName | 
    Set-ClusterParameter -Multiple @{
        "Address"="$ILBIP";
        "ProbePort"="59999";
        "SubnetMask"="255.255.255.255";
        "Network"="$ClusterNetworkName";
        "EnableDhcp"=0
    }

# Start listener
Start-ClusterResource $IPResourceName
```

Repeat for secondary region listener.

### Step 9: Verify Replication

```sql
-- Check AG status
SELECT 
    ag.name AS AvailabilityGroup,
    ar.replica_server_name AS ReplicaServer,
    ar.availability_mode_desc AS Mode,
    ars.synchronization_health_desc AS Health,
    drs.database_name,
    drs.synchronization_state_desc AS SyncState,
    drs.log_send_queue_size AS LogSendQueue_KB,
    drs.redo_queue_size AS RedoQueue_KB
FROM sys.availability_groups ag
JOIN sys.availability_replicas ar ON ag.group_id = ar.group_id
JOIN sys.dm_hadr_availability_replica_states ars ON ar.replica_id = ars.replica_id
LEFT JOIN sys.dm_hadr_database_replica_states drs ON ar.replica_id = drs.replica_id
ORDER BY ag.name, ar.replica_server_name;
```

**Expected Results:**

```
AvailabilityGroup | ReplicaServer    | Mode         | SyncState
------------------|------------------|--------------|-------------
MyAppAG           | primary-sql-1    | SYNCHRONOUS  | SYNCHRONIZED
MyAppAG           | primary-sql-2    | SYNCHRONOUS  | SYNCHRONIZED
MyAppAG           | secondary-sql-1  | ASYNCHRONOUS | SYNCHRONIZING
MyAppAG           | secondary-sql-2  | ASYNCHRONOUS | SYNCHRONIZING
```

## Architecture Summary

```
Primary Region (East US)
├── primary-sql-1 (Primary) ──┐
│                              ├─► SYNCHRONOUS replication
├── primary-sql-2 (Secondary)─┘
│
└── Internal LB (10.10.3.4)
    └── Listener: MyAppListener

                    │
                    │ VNet Peering
                    ▼
            ASYNCHRONOUS replication
                    │
                    ▼

Secondary Region (East US 2)
├── secondary-sql-1 (Async) ──┐
│                              ├─► SYNCHRONOUS replication
├── secondary-sql-2 (Async) ──┘
│
└── Internal LB (10.11.3.4)
    └── Listener: MyAppListener
```

## Connection Strings

### Normal Operations (Primary)

```
Server=MyAppListener,1433;Database=MyDatabase;User Id=AppUser;Password=xxx;
```

### After Failover to Secondary

1. **Manual Failover** (planned):
   ```sql
   ALTER AVAILABILITY GROUP [MyAppAG] FAILOVER;
   ```

2. **Forced Failover** (data loss possible):
   ```sql
   ALTER AVAILABILITY GROUP [MyAppAG] FORCE_FAILOVER_ALLOW_DATA_LOSS;
   ```

3. Update applications to use secondary listener or use Traffic Manager

## RPO and RTO

| Scenario | RPO | RTO |
|----------|-----|-----|
| Primary SQL-1 failure | 0 seconds | <30 seconds (automatic) |
| Primary region failure | <5 seconds | 5-15 minutes (manual) |
| Complete disaster | <5 seconds | 15-30 minutes (manual) |

## Monitoring

### Key Metrics

```sql
-- Replication lag
SELECT 
    ar.replica_server_name,
    drs.database_name,
    drs.last_commit_time,
    DATEDIFF(s, drs.last_commit_time, GETDATE()) AS Lag_Seconds
FROM sys.dm_hadr_database_replica_states drs
JOIN sys.availability_replicas ar ON drs.replica_id = ar.replica_id
WHERE ar.availability_mode_desc = 'ASYNCHRONOUS_COMMIT';
```

### Alerts

Set up alerts for:
- Replication lag > 30 seconds
- AG health not "HEALTHY"
- Synchronization state not "SYNCHRONIZING"
- Failed automatic failover

## Troubleshooting

### Common Issues

**1. Endpoint not accessible**
```powershell
# Check firewall
Test-NetConnection -ComputerName secondary-sql-1 -Port 5022

# Verify endpoint
SELECT * FROM sys.tcp_endpoints WHERE type_desc = 'DATABASE_MIRRORING';
```

**2. Listener not responding**
```powershell
# Check cluster resource
Get-ClusterResource | Where-Object ResourceType -eq "IP Address"

# Restart listener
Stop-ClusterResource -Name "MyAppListener"
Start-ClusterResource -Name "MyAppListener"
```

**3. High replication lag**
- Check network connectivity between regions
- Verify SQL Server isn't CPU/IO bound
- Consider increasing log cache size

## Best Practices

✅ **Always test failover procedures**
✅ **Monitor replication lag continuously**
✅ **Document runbooks for DR scenarios**
✅ **Perform monthly DR drills**
✅ **Keep SQL Server patched**
✅ **Use readable secondary for reporting**
✅ **Backup to geo-redundant storage**

## Next Steps After Configuration

1. ✅ Test automatic failover within primary region
2. ✅ Test manual failover to secondary region
3. ✅ Configure application connection strings
4. ✅ Set up monitoring and alerts
5. ✅ Document failover procedures
6. ✅ Train operations team on DR process
7. ✅ Schedule monthly DR drills

---

**Note**: This configuration provides:
- **Zero RPO** within region (synchronous)
- **<5 second RPO** between regions (asynchronous)
- **Automatic failover** within region
- **Manual failover** between regions

