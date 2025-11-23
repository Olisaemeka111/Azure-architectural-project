# Azure Multi-Region HA - Development Environment Deployment Script

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Azure Multi-Region HA Deployment" -ForegroundColor Cyan
Write-Host "Environment: DEVELOPMENT" -ForegroundColor Yellow
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Set Terraform path
$TF_PATH = "$env:LOCALAPPDATA\Programs\Terraform\terraform.exe"

# Verify Terraform is installed
if (!(Test-Path $TF_PATH)) {
    Write-Host "ERROR: Terraform not found at $TF_PATH" -ForegroundColor Red
    Write-Host "Please install Terraform first." -ForegroundColor Red
    exit 1
}

Write-Host "Terraform found" -ForegroundColor Green

# Set credentials
Write-Host ""
Write-Host "Setting environment variables..." -ForegroundColor Cyan
$env:TF_VAR_admin_password = "DevP@ssw0rd123!Complex"
$env:TF_VAR_sql_admin_password = "SQLDevP@ssw0rd123!"
Write-Host "Credentials set" -ForegroundColor Green

# Check Azure login
Write-Host ""
Write-Host "Checking Azure authentication..." -ForegroundColor Cyan
try {
    $account = az account show 2>$null | ConvertFrom-Json
    Write-Host "Logged into Azure as: $($account.user.name)" -ForegroundColor Green
    Write-Host "  Subscription: $($account.name)" -ForegroundColor Yellow
} catch {
    Write-Host "ERROR: Not logged into Azure" -ForegroundColor Red
    Write-Host "Please run 'az login' first" -ForegroundColor Red
    exit 1
}

# Terraform Plan
Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Creating Terraform Plan..." -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Run plan and capture output
$planOutput = & $TF_PATH plan "-var-file=terraform.tfvars.dev" "-out=dev.tfplan" 2>&1 | Out-String

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "ERROR: Terraform plan failed!" -ForegroundColor Red
    exit 1
}

# Parse resource count from plan summary
$resourceCount = 0
if ($planOutput -match "Plan: (\d+) to add") {
    $resourceCount = [int]$matches[1]
}

# Count resources by looking for actual resource declarations (# resource "type" "name")
# This avoids counting references to resources
$resourceTypes = @{
    'Virtual Machines' = '#\s+resource\s+"azurerm_windows_virtual_machine"|#\s+resource\s+"azurerm_linux_virtual_machine"'
    'Network Interfaces' = '#\s+resource\s+"azurerm_network_interface"'
    'Load Balancers' = '#\s+resource\s+"azurerm_lb"'
    'Public IPs' = '#\s+resource\s+"azurerm_public_ip"'
    'Virtual Networks' = '#\s+resource\s+"azurerm_virtual_network"'
    'Subnets' = '#\s+resource\s+"azurerm_subnet"'
    'NSGs' = '#\s+resource\s+"azurerm_network_security_group"'
    'Managed Disks' = '#\s+resource\s+"azurerm_managed_disk"'
    'Bastion Hosts' = '#\s+resource\s+"azurerm_bastion_host"'
    'Storage Accounts' = '#\s+resource\s+"azurerm_storage_account"'
    'Traffic Manager' = '#\s+resource\s+"azurerm_traffic_manager_profile"|#\s+resource\s+"azurerm_traffic_manager_azure_endpoint"'
    'Availability Sets' = '#\s+resource\s+"azurerm_availability_set"'
    'LB Rules' = '#\s+resource\s+"azurerm_lb_rule"'
    'LB Probes' = '#\s+resource\s+"azurerm_lb_probe"'
    'LB Backend Pools' = '#\s+resource\s+"azurerm_lb_backend_address_pool"'
    'NSG Associations' = '#\s+resource\s+"azurerm_subnet_network_security_group_association"'
    'NIC Associations' = '#\s+resource\s+"azurerm_network_interface_backend_address_pool_association"'
    'Disk Attachments' = '#\s+resource\s+"azurerm_virtual_machine_data_disk_attachment"'
    'VNet Peerings' = '#\s+resource\s+"azurerm_virtual_network_peering"'
    'SQL VM Extensions' = '#\s+resource\s+"azurerm_mssql_virtual_machine"'
    'VM Extensions' = '#\s+resource\s+"azurerm_virtual_machine_extension"'
    'Resource Groups' = '#\s+resource\s+"azurerm_resource_group"'
    'Random Strings' = '#\s+resource\s+"random_string"'
}

$resourceCounts = @{}
$totalCounted = 0
foreach ($type in $resourceTypes.Keys) {
    $pattern = $resourceTypes[$type]
    $count = ([regex]::Matches($planOutput, $pattern, [System.Text.RegularExpressions.RegexOptions]::Multiline)).Count
    if ($count -gt 0) {
        $resourceCounts[$type] = $count
        $totalCounted += $count
    }
}

# Also get specific counts for cost calculation (with defaults)
$vmCount = if ($resourceCounts['Virtual Machines']) { $resourceCounts['Virtual Machines'] } else { 0 }
$nicCount = if ($resourceCounts['Network Interfaces']) { $resourceCounts['Network Interfaces'] } else { 0 }
$lbCount = if ($resourceCounts['Load Balancers']) { $resourceCounts['Load Balancers'] } else { 0 }
$pipCount = if ($resourceCounts['Public IPs']) { $resourceCounts['Public IPs'] } else { 0 }
$diskCount = if ($resourceCounts['Managed Disks']) { $resourceCounts['Managed Disks'] } else { 0 }
$bastionCount = if ($resourceCounts['Bastion Hosts']) { $resourceCounts['Bastion Hosts'] } else { 0 }
$storageCount = if ($resourceCounts['Storage Accounts']) { $resourceCounts['Storage Accounts'] } else { 0 }
$tmCount = if ($resourceCounts['Traffic Manager']) { $resourceCounts['Traffic Manager'] } else { 0 }

# Extract VM sizes from plan output (look for size = "..." in VM resources)
$vmSizeMatches = [regex]::Matches($planOutput, '(?s)azurerm_windows_virtual_machine[^}]+?size\s*=\s*"([^"]+)"')
$vmSizes = $vmSizeMatches | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique

# Count VMs by size (count occurrences of each size in VM resources)
$vmSizeCounts = @{}
foreach ($size in $vmSizes) {
    # Count how many times this size appears in VM resource blocks
    $pattern = "(?s)azurerm_windows_virtual_machine[^}]+?size\s*=\s*`"$size`""
    $count = ([regex]::Matches($planOutput, $pattern)).Count
    if ($count -gt 0) {
        $vmSizeCounts[$size] = $count
    }
}

# If no VMs found by regex, try simpler pattern
if ($vmSizeCounts.Count -eq 0) {
    $simpleMatches = [regex]::Matches($planOutput, 'size\s*=\s*"([^"]+)"')
    foreach ($match in $simpleMatches) {
        $size = $match.Groups[1].Value
        if ($size -match 'Standard_') {
            if ($vmSizeCounts.ContainsKey($size)) {
                $vmSizeCounts[$size]++
            } else {
                $vmSizeCounts[$size] = 1
            }
        }
    }
}

# vCPU and cost lookup tables
$vCPUPerSize = @{
    "Standard_B1s" = 1; "Standard_B1ms" = 1; "Standard_B2s" = 2; "Standard_B2ms" = 2
    "Standard_B4ms" = 4; "Standard_D2s_v3" = 2; "Standard_D4s_v3" = 4
    "Standard_E4s_v3" = 4; "Standard_E8s_v3" = 8
}

$costPerVM = @{
    "Standard_B1s" = 5.00; "Standard_B1ms" = 10.00; "Standard_B2s" = 10.00
    "Standard_B2ms" = 20.00; "Standard_B4ms" = 40.00; "Standard_D2s_v3" = 70.00
    "Standard_D4s_v3" = 140.00; "Standard_E4s_v3" = 300.00; "Standard_E8s_v3" = 600.00
}

# Calculate total vCPUs and costs from actual plan
$totalVCPUs = 0
$vmCost = 0
foreach ($size in $vmSizeCounts.Keys) {
    $count = $vmSizeCounts[$size]
    $vCPU = if ($vCPUPerSize.ContainsKey($size)) { $vCPUPerSize[$size] } else { 1 }
    $cost = if ($costPerVM.ContainsKey($size)) { $costPerVM[$size] } else { 10.00 }
    $totalVCPUs += $count * $vCPU
    $vmCost += $count * $cost
}

# Additional costs (fixed monthly costs)
$lbCost = $lbCount * 25.00  # ~$25/month per load balancer
$bastionCost = $bastionCount * 140.00  # ~$140/month per bastion
$storageCost = $storageCount * 5.00  # ~$5/month for small storage
$tmCost = $tmCount * 5.00  # ~$5/month for traffic manager
$pipCost = $pipCount * 3.00  # ~$3/month per public IP
$diskCost = $diskCount * 0.10  # ~$0.10/GB/month for premium disks (estimate based on size)

# Estimate disk costs (512GB data + 256GB log per SQL VM, 128GB per AD VM)
$sqlDiskCost = ($vmSizeCounts.Values | Measure-Object -Sum).Sum * 0  # Will calculate separately
$sqlDiskCost = 0
if ($planOutput -match 'disk_size_gb\s*=\s*(\d+)') {
    $diskSizes = [regex]::Matches($planOutput, 'disk_size_gb\s*=\s*(\d+)')
    foreach ($match in $diskSizes) {
        $sizeGB = [int]$match.Groups[1].Value
        $sqlDiskCost += $sizeGB * 0.17  # Premium SSD ~$0.17/GB/month
    }
}

$estimatedCost = $vmCost + $lbCost + $bastionCost + $storageCost + $tmCost + $pipCost + ($sqlDiskCost * 0.5)  # Rough estimate

# Confirm deployment
Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Ready to Deploy!" -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "TOTAL TERRAFORM RESOURCES: $resourceCount" -ForegroundColor White
Write-Host "(This includes supporting resources like NICs, disks, associations, etc.)" -ForegroundColor Gray
Write-Host ""
Write-Host "INFRASTRUCTURE COMPONENTS (as shown in architecture diagram):" -ForegroundColor Cyan
Write-Host "  Virtual Machines: $vmCount" -ForegroundColor White
Write-Host "  Load Balancers: $lbCount" -ForegroundColor White
Write-Host "  Virtual Networks: $($resourceCounts['Virtual Networks'])" -ForegroundColor White
Write-Host "  Azure Bastion: $bastionCount" -ForegroundColor White
Write-Host "  Storage Accounts: $storageCount" -ForegroundColor White
Write-Host "  Traffic Manager: $tmCount" -ForegroundColor White
Write-Host ""
Write-Host "SUPPORTING RESOURCES (required by Azure/Terraform):" -ForegroundColor Yellow
$supportingCount = $resourceCount - $vmCount - $lbCount - ($resourceCounts['Virtual Networks']) - $bastionCount - $storageCount - $tmCount
Write-Host "  Network Interfaces, Disks, NSGs, Subnets, Associations, etc.: $supportingCount" -ForegroundColor Gray
Write-Host ""
Write-Host "Detailed Resource Breakdown:" -ForegroundColor Cyan
foreach ($type in ($resourceCounts.Keys | Sort-Object)) {
    $count = $resourceCounts[$type]
    Write-Host "  $type : $count" -ForegroundColor Gray
}
Write-Host ""
Write-Host "VM Configuration (from plan):" -ForegroundColor Cyan
if ($vmSizeCounts.Count -gt 0) {
    foreach ($size in ($vmSizeCounts.Keys | Sort-Object)) {
        $count = $vmSizeCounts[$size]
        $vCPU = if ($vCPUPerSize.ContainsKey($size)) { $vCPUPerSize[$size] } else { 1 }
        Write-Host "  $size : $count VMs ($($count * $vCPU) vCPUs total)" -ForegroundColor Gray
    }
} else {
    Write-Host "  (Could not parse VM sizes from plan)" -ForegroundColor Yellow
}
Write-Host ""
if ($totalVCPUs -gt 0) {
    Write-Host "Total vCPUs: $totalVCPUs" -ForegroundColor White
} else {
    Write-Host "Total vCPUs: (could not calculate)" -ForegroundColor Yellow
}
Write-Host ""
# Calculate cost values first
$vmCostRounded = [math]::Round($vmCost, 0)
$lbCostRounded = [math]::Round($lbCost, 0)
$bastionCostRounded = [math]::Round($bastionCost, 0)
$storageDiskCost = [math]::Round($storageCost + ($sqlDiskCost * 0.5), 0)
$networkingCost = [math]::Round($pipCost + $tmCost, 0)
$totalCostRounded = [math]::Round($estimatedCost, 0)

Write-Host "Estimated Monthly Cost Breakdown:" -ForegroundColor Cyan
Write-Host "  VMs: ~`$$vmCostRounded" -ForegroundColor Gray
Write-Host "  Load Balancers: ~`$$lbCostRounded" -ForegroundColor Gray
Write-Host "  Azure Bastion: ~`$$bastionCostRounded" -ForegroundColor Gray
Write-Host "  Storage & Disks: ~`$$storageDiskCost" -ForegroundColor Gray
Write-Host "  Networking (IPs, TM): ~`$$networkingCost" -ForegroundColor Gray
Write-Host "  TOTAL: ~`$$totalCostRounded USD" -ForegroundColor Yellow
Write-Host ""
Write-Host "Deployment time: ~30-45 minutes" -ForegroundColor Yellow
Write-Host ""

$confirm = Read-Host "Do you want to proceed with deployment? (yes/no)"

if ($confirm -ne "yes") {
    Write-Host ""
    Write-Host "Deployment cancelled." -ForegroundColor Yellow
    exit 0
}

# Deploy
Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Deploying Infrastructure..." -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

& $TF_PATH apply dev.tfplan

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "======================================" -ForegroundColor Green
    Write-Host "Deployment Successful!" -ForegroundColor Green
    Write-Host "======================================" -ForegroundColor Green
    Write-Host ""
    
    Write-Host "Saving outputs..." -ForegroundColor Cyan
    & $TF_PATH output | Out-File -FilePath "dev-outputs.txt"
    Write-Host "Outputs saved to dev-outputs.txt" -ForegroundColor Green
    Write-Host ""
    
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "1. Configure Active Directory domain controllers"
    Write-Host "2. Set up SQL Always On availability groups"
    Write-Host "3. Deploy your applications"
    Write-Host ""
    Write-Host "See DEPLOYMENT_GUIDE.md for detailed instructions."
    Write-Host ""
} else {
    Write-Host ""
    Write-Host "ERROR: Deployment failed!" -ForegroundColor Red
    exit 1
}
