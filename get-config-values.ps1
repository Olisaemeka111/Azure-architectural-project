# Get Configuration Values for Post-Deployment Setup

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Configuration Values for Next Steps" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Get Terraform outputs
Write-Host "Getting Terraform outputs..." -ForegroundColor Yellow
$outputs = terraform output -json | ConvertFrom-Json

Write-Host ""
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "CONNECTION INFORMATION" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Traffic Manager:" -ForegroundColor Yellow
Write-Host "  FQDN: $($outputs.traffic_manager_fqdn.value)" -ForegroundColor White
Write-Host ""

Write-Host "PRIMARY REGION (East US):" -ForegroundColor Cyan
Write-Host "  Web Load Balancer IP: $($outputs.primary_web_lb_ip.value)" -ForegroundColor White
Write-Host "  Bastion FQDN: $($outputs.primary_bastion_fqdn.value)" -ForegroundColor White
Write-Host "  Resource Group: ha-multiregion-dev-primary-rg" -ForegroundColor Gray
Write-Host ""

Write-Host "SECONDARY REGION (West US 2):" -ForegroundColor Cyan
Write-Host "  Web Load Balancer IP: $($outputs.secondary_web_lb_ip.value)" -ForegroundColor White
Write-Host "  Bastion FQDN: $($outputs.secondary_bastion_fqdn.value)" -ForegroundColor White
Write-Host "  Resource Group: ha-multiregion-dev-secondary-rg" -ForegroundColor Gray
Write-Host ""

Write-Host "Cloud Witness Storage Account:" -ForegroundColor Yellow
Write-Host "  Name: $($outputs.cloud_witness_storage_account.value)" -ForegroundColor White
Write-Host ""

# Get storage account key
Write-Host "Getting storage account key..." -ForegroundColor Yellow
try {
    $storageKey = az storage account keys list `
        --resource-group ha-multiregion-dev-primary-rg `
        --name $($outputs.cloud_witness_storage_account.value) `
        --query "[0].value" -o tsv 2>$null
    
    if ($storageKey) {
        Write-Host "  Key: $storageKey" -ForegroundColor White
    } else {
        Write-Host "  Key: (Run manually: az storage account keys list --resource-group ha-multiregion-dev-primary-rg --name $($outputs.cloud_witness_storage_account.value) --query '[0].value' -o tsv)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "  Key: (Could not retrieve automatically)" -ForegroundColor Yellow
    Write-Host "  Run: az storage account keys list --resource-group ha-multiregion-dev-primary-rg --name $($outputs.cloud_witness_storage_account.value) --query '[0].value' -o tsv" -ForegroundColor Gray
}
Write-Host ""

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "VM NAMES" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Active Directory VMs:" -ForegroundColor Yellow
Write-Host "  Primary:" -ForegroundColor Cyan
foreach ($vm in $outputs.primary_ad_vm_names.value) {
    Write-Host "    - $vm" -ForegroundColor White
}
Write-Host "  Secondary:" -ForegroundColor Cyan
foreach ($vm in $outputs.secondary_ad_vm_names.value) {
    Write-Host "    - $vm" -ForegroundColor White
}
Write-Host ""

Write-Host "SQL Server VMs:" -ForegroundColor Yellow
Write-Host "  Primary:" -ForegroundColor Cyan
foreach ($vm in $outputs.primary_sql_vm_names.value) {
    Write-Host "    - $vm" -ForegroundColor White
}
Write-Host "  Secondary:" -ForegroundColor Cyan
foreach ($vm in $outputs.secondary_sql_vm_names.value) {
    Write-Host "    - $vm" -ForegroundColor White
}
Write-Host ""

# Get SQL Load Balancer IPs
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "SQL LOAD BALANCER IPs" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

if ($outputs.primary_sql_lb_ip) {
    Write-Host "  Primary SQL LB IP: $($outputs.primary_sql_lb_ip.value)" -ForegroundColor White
} else {
    Write-Host "  Primary SQL LB IP: (Not available in outputs)" -ForegroundColor Yellow
}

if ($outputs.secondary_sql_lb_ip) {
    Write-Host "  Secondary SQL LB IP: $($outputs.secondary_sql_lb_ip.value)" -ForegroundColor White
} else {
    Write-Host "  Secondary SQL LB IP: (Not available in outputs)" -ForegroundColor Yellow
}
Write-Host ""

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "CREDENTIALS (from deploy-dev.ps1)" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Admin Password: DevP@ssw0rd123!Complex" -ForegroundColor White
Write-Host "SQL Admin Password: SQLDevP@ssw0rd123!" -ForegroundColor White
Write-Host "DSRM Password: DevDSRMP@ssw0rd123!" -ForegroundColor White
Write-Host ""

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "NEXT STEPS" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Review NEXT_STEPS.md for detailed configuration guide" -ForegroundColor White
Write-Host "2. Start with Phase 1: Active Directory Configuration" -ForegroundColor White
Write-Host "3. Then proceed to Phase 2: SQL Server Always On" -ForegroundColor White
Write-Host ""

