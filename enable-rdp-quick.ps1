# Quick RDP Enable Script for Azure VMs

param(
    [Parameter(Mandatory=$false)]
    [string]$VMName = "ha-multiregion-primary-dc-1",
    
    [Parameter(Mandatory=$false)]
    [string]$ResourceGroup = "ha-multiregion-dev-primary-rg"
)

Write-Host "======================================" -ForegroundColor Cyan
Write-Host "Enabling RDP for VM: $VMName" -ForegroundColor Cyan
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""

# Get VM details
Write-Host "Getting VM network information..." -ForegroundColor Yellow
$vmInfo = az vm show --resource-group $ResourceGroup --name $VMName --query "{nicId: networkProfile.networkInterfaces[0].id}" -o json | ConvertFrom-Json
$nicId = $vmInfo.nicId

# Get NIC name
$nicName = $nicId | Split-Path -Leaf
Write-Host "Network Interface: $nicName" -ForegroundColor Gray

# Get NSG from NIC
$nicInfo = az network nic show --ids $nicId --query "{nsgId: networkSecurityGroup.id}" -o json | ConvertFrom-Json
$nsgId = $nicInfo.nsgId
$nsgName = $nsgId | Split-Path -Leaf
Write-Host "Network Security Group: $nsgName" -ForegroundColor Gray
Write-Host ""

# Check if RDP rule already exists
Write-Host "Checking for existing RDP rule..." -ForegroundColor Yellow
$existingRule = az network nsg rule show --resource-group $ResourceGroup --nsg-name $nsgName --name AllowRDP 2>$null

if ($LASTEXITCODE -eq 0) {
    Write-Host "RDP rule already exists. Skipping..." -ForegroundColor Green
} else {
    Write-Host "Adding RDP rule to NSG..." -ForegroundColor Yellow
    az network nsg rule create `
        --resource-group $ResourceGroup `
        --nsg-name $nsgName `
        --name AllowRDP `
        --priority 1000 `
        --protocol Tcp `
        --destination-port-ranges 3389 `
        --access Allow `
        --direction Inbound `
        --source-address-prefixes Internet
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "RDP rule added successfully!" -ForegroundColor Green
    } else {
        Write-Host "Failed to add RDP rule!" -ForegroundColor Red
        exit 1
    }
}
Write-Host ""

# Check if public IP already exists
$publicIPName = "$VMName-rdp-ip"
Write-Host "Checking for existing public IP..." -ForegroundColor Yellow
$existingIP = az network public-ip show --resource-group $ResourceGroup --name $publicIPName 2>$null

if ($LASTEXITCODE -eq 0) {
    Write-Host "Public IP already exists. Getting address..." -ForegroundColor Green
    $publicIP = az network public-ip show --resource-group $ResourceGroup --name $publicIPName --query "ipAddress" -o tsv
} else {
    Write-Host "Creating public IP..." -ForegroundColor Yellow
    az network public-ip create `
        --resource-group $ResourceGroup `
        --name $publicIPName `
        --sku Standard `
        --allocation-method Static
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Public IP created!" -ForegroundColor Green
        $publicIP = az network public-ip show --resource-group $ResourceGroup --name $publicIPName --query "ipAddress" -o tsv
    } else {
        Write-Host "Failed to create public IP!" -ForegroundColor Red
        exit 1
    }
}
Write-Host ""

# Associate public IP to NIC
Write-Host "Associating public IP to network interface..." -ForegroundColor Yellow
az network nic ip-config update `
    --resource-group $ResourceGroup `
    --nic-name $nicName `
    --name internal `
    --public-ip-address $publicIPName

if ($LASTEXITCODE -eq 0) {
    Write-Host "Public IP associated successfully!" -ForegroundColor Green
} else {
    Write-Host "Failed to associate public IP!" -ForegroundColor Red
    exit 1
}
Write-Host ""

# Enable RDP in Windows Firewall (if we can connect via Bastion)
Write-Host "======================================" -ForegroundColor Cyan
Write-Host "RDP ENABLED!" -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Connection Details:" -ForegroundColor Yellow
Write-Host "  Public IP: $publicIP" -ForegroundColor White
Write-Host "  Username: azureadmin" -ForegroundColor White
Write-Host "  Password: DevP@ssw0rd123!Complex" -ForegroundColor White
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Open Remote Desktop Connection (mstsc.exe)" -ForegroundColor White
Write-Host "2. Enter the Public IP address above" -ForegroundColor White
Write-Host "3. Enter credentials when prompted" -ForegroundColor White
Write-Host ""
Write-Host "Note: You may need to enable RDP in Windows Firewall on the VM" -ForegroundColor Yellow
Write-Host "Connect via Bastion first and run:" -ForegroundColor Gray
Write-Host "  Enable-NetFirewallRule -DisplayGroup 'Remote Desktop'" -ForegroundColor Gray
Write-Host ""

