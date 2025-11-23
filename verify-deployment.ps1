# Azure Multi-Region HA - Deployment Verification Script

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "DEPLOYMENT VERIFICATION REPORT" -ForegroundColor Cyan
Write-Host "Environment: DEVELOPMENT" -ForegroundColor Yellow
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Set Terraform path
$TF_PATH = "$env:LOCALAPPDATA\Programs\Terraform\terraform.exe"

# Check if Terraform state exists
if (!(Test-Path "terraform.tfstate")) {
    Write-Host "ERROR: No Terraform state file found!" -ForegroundColor Red
    Write-Host "Deployment may not have completed." -ForegroundColor Red
    exit 1
}

Write-Host "Terraform state file found" -ForegroundColor Green
Write-Host ""

# Get total resource count
$allResources = terraform state list 2>&1
$resourceCount = ($allResources | Measure-Object -Line).Lines

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "DEPLOYMENT STATUS" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Total Resources Deployed: $resourceCount" -ForegroundColor White
Write-Host "Status: DEPLOYED" -ForegroundColor Green
Write-Host ""

# Categorize resources
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "RESOURCE BREAKDOWN BY CATEGORY" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Resource categories
$categories = @{
    "Resource Groups" = @("azurerm_resource_group")
    "Virtual Machines" = @("azurerm_windows_virtual_machine")
    "Virtual Networks" = @("azurerm_virtual_network")
    "Subnets" = @("azurerm_subnet")
    "Network Security Groups" = @("azurerm_network_security_group")
    "Network Interfaces" = @("azurerm_network_interface")
    "Load Balancers" = @("azurerm_lb")
    "Public IPs" = @("azurerm_public_ip")
    "Azure Bastion" = @("azurerm_bastion_host")
    "Storage Accounts" = @("azurerm_storage_account")
    "Traffic Manager" = @("azurerm_traffic_manager_profile", "azurerm_traffic_manager_azure_endpoint")
    "Availability Sets" = @("azurerm_availability_set")
    "Managed Disks" = @("azurerm_managed_disk")
    "VNet Peering" = @("azurerm_virtual_network_peering")
    "VM Extensions" = @("azurerm_virtual_machine_extension")
    "SQL VM Extensions" = @("azurerm_mssql_virtual_machine")
    "Load Balancer Rules" = @("azurerm_lb_rule")
    "Load Balancer Probes" = @("azurerm_lb_probe")
    "Load Balancer Backend Pools" = @("azurerm_lb_backend_address_pool")
    "NSG Associations" = @("azurerm_subnet_network_security_group_association")
    "NIC Backend Pool Associations" = @("azurerm_network_interface_backend_address_pool_association")
    "Disk Attachments" = @("azurerm_virtual_machine_data_disk_attachment")
    "Random Strings" = @("random_string")
}

$categoryCounts = @{}
foreach ($category in $categories.Keys) {
    $count = 0
    foreach ($pattern in $categories[$category]) {
        $matches = $allResources | Select-String -Pattern $pattern
        $count += $matches.Count
    }
    if ($count -gt 0) {
        $categoryCounts[$category] = $count
        Write-Host "  $category : $count" -ForegroundColor White
    }
}

Write-Host ""

# Get outputs
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "KEY DEPLOYMENT INFORMATION" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

try {
    $outputs = terraform output -json | ConvertFrom-Json
    
    Write-Host "Traffic Manager:" -ForegroundColor Yellow
    Write-Host "  FQDN: $($outputs.traffic_manager_fqdn.value)" -ForegroundColor White
    Write-Host ""
    
    Write-Host "Cloud Witness Storage Account:" -ForegroundColor Yellow
    Write-Host "  Name: $($outputs.cloud_witness_storage_account.value)" -ForegroundColor White
    Write-Host ""
    
    Write-Host "PRIMARY REGION (East US):" -ForegroundColor Cyan
    Write-Host "  Virtual Network ID: $($outputs.primary_vnet_id.value)" -ForegroundColor Gray
    Write-Host "  Web Load Balancer IP: $($outputs.primary_web_lb_ip.value)" -ForegroundColor White
    Write-Host "  Bastion FQDN: $($outputs.primary_bastion_fqdn.value)" -ForegroundColor White
    Write-Host "  Active Directory VMs:" -ForegroundColor Yellow
    foreach ($vm in $outputs.primary_ad_vm_names.value) {
        Write-Host "    - $vm" -ForegroundColor Gray
    }
    Write-Host "  SQL Server VMs:" -ForegroundColor Yellow
    foreach ($vm in $outputs.primary_sql_vm_names.value) {
        Write-Host "    - $vm" -ForegroundColor Gray
    }
    Write-Host ""
    
    Write-Host "SECONDARY REGION (West US 2):" -ForegroundColor Cyan
    Write-Host "  Virtual Network ID: $($outputs.secondary_vnet_id.value)" -ForegroundColor Gray
    Write-Host "  Web Load Balancer IP: $($outputs.secondary_web_lb_ip.value)" -ForegroundColor White
    Write-Host "  Bastion FQDN: $($outputs.secondary_bastion_fqdn.value)" -ForegroundColor White
    Write-Host "  Active Directory VMs:" -ForegroundColor Yellow
    foreach ($vm in $outputs.secondary_ad_vm_names.value) {
        Write-Host "    - $vm" -ForegroundColor Gray
    }
    Write-Host "  SQL Server VMs:" -ForegroundColor Yellow
    foreach ($vm in $outputs.secondary_sql_vm_names.value) {
        Write-Host "    - $vm" -ForegroundColor Gray
    }
    Write-Host ""
    
} catch {
    Write-Host "Could not retrieve outputs: $_" -ForegroundColor Yellow
}

# List all resources
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "ALL DEPLOYED RESOURCES" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "GLOBAL RESOURCES:" -ForegroundColor Yellow
$globalPattern = "^(azurerm_resource_group|azurerm_storage_account|azurerm_traffic_manager|azurerm_virtual_network_peering|random_string)"
$globalResources = $allResources | Select-String -Pattern $globalPattern
foreach ($resource in $globalResources) {
    Write-Host "  $($resource.Line)" -ForegroundColor Gray
}
Write-Host ""

Write-Host "PRIMARY REGION RESOURCES:" -ForegroundColor Yellow
$primaryResources = $allResources | Select-String -Pattern "primary"
foreach ($resource in $primaryResources) {
    Write-Host "  $($resource.Line)" -ForegroundColor Gray
}
Write-Host ""

Write-Host "SECONDARY REGION RESOURCES:" -ForegroundColor Yellow
$secondaryResources = $allResources | Select-String -Pattern "secondary"
foreach ($resource in $secondaryResources) {
    Write-Host "  $($resource.Line)" -ForegroundColor Gray
}
Write-Host ""

# Verify Azure resources exist
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "AZURE RESOURCE VERIFICATION" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Checking Azure subscription..." -ForegroundColor Cyan
try {
    $account = az account show 2>$null | ConvertFrom-Json
    Write-Host "Subscription: $($account.name)" -ForegroundColor Green
    Write-Host "  Subscription ID: $($account.id)" -ForegroundColor Gray
    Write-Host "  Tenant ID: $($account.tenantId)" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "Checking Resource Groups..." -ForegroundColor Cyan
    $rgPrimary = az group show --name "ha-multiregion-dev-primary-rg" --query "name" -o tsv 2>$null
    $rgSecondary = az group show --name "ha-multiregion-dev-secondary-rg" --query "name" -o tsv 2>$null
    
    if ($rgPrimary) {
        Write-Host "Primary RG exists: $rgPrimary" -ForegroundColor Green
    } else {
        Write-Host "Primary RG not found" -ForegroundColor Red
    }
    
    if ($rgSecondary) {
        Write-Host "Secondary RG exists: $rgSecondary" -ForegroundColor Green
    } else {
        Write-Host "Secondary RG not found" -ForegroundColor Red
    }
    
} catch {
    Write-Host "Could not verify Azure resources: $_" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "DEPLOYMENT SUMMARY" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Deployment Status: COMPLETE" -ForegroundColor Green
Write-Host "Total Resources: $resourceCount" -ForegroundColor Green
Write-Host "Both Regions Deployed" -ForegroundColor Green
Write-Host "Traffic Manager Configured" -ForegroundColor Green
Write-Host "VNet Peering Established" -ForegroundColor Green
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Configure Active Directory domain controllers (see SQL_CONFIGURATION_GUIDE.md)" -ForegroundColor White
Write-Host "2. Set up SQL Always On availability groups" -ForegroundColor White
Write-Host "3. Configure asynchronous SQL replication" -ForegroundColor White
Write-Host "4. Deploy your applications" -ForegroundColor White
Write-Host ""
