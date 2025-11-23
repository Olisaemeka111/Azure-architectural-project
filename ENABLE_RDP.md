# How to Enable RDP Access to VMs

## ⚠️ Security Note

**Azure Bastion is the recommended secure method** because:
- No public IPs exposed
- No open ports to the internet
- Encrypted connection through Azure
- No need to manage NSG rules

However, if you need RDP access, here's how to enable it.

---

## Option 1: Enable RDP via Azure Portal (Quick Method)

### Step 1: Add RDP Rule to Network Security Group

1. Go to **Azure Portal** → **Resource Groups** → `ha-multiregion-dev-primary-rg`
2. Find the NSG: `ha-multiregion-dev-primary-vnet-ad-nsg`
3. Click on it → **Inbound security rules**
4. Click **+ Add**
5. Configure:
   - **Source**: `Any` or `Internet` (or your IP for better security)
   - **Source port ranges**: `*`
   - **Destination**: `Any`
   - **Destination port ranges**: `3389`
   - **Protocol**: `TCP`
   - **Action**: `Allow`
   - **Priority**: `1000`
   - **Name**: `AllowRDP`
6. Click **Add**

### Step 2: Assign Public IP to VM (Temporary)

1. Go to **Virtual Machines** → `ha-multiregion-primary-dc-1`
2. Click **Networking** (left menu)
3. Click on the network interface
4. Click **IP configurations** → Click on `internal`
5. Under **Public IP address**, click **Associate**
6. Click **Create new** → Name: `dc1-rdp-ip` → Click **OK**
7. Click **Save**

### Step 3: Get the Public IP Address

1. Go back to the VM → **Networking**
2. Find the **Public IP address** (it will show the new IP)
3. Copy the IP address

### Step 4: Connect via RDP

1. Open **Remote Desktop Connection** (mstsc.exe)
2. Enter the **Public IP address**
3. Username: `azureadmin`
4. Password: `DevP@ssw0rd123!Complex`
5. Click **Connect**

---

## Option 2: Enable RDP via Azure CLI (Faster)

Run these commands in PowerShell:

```powershell
# 1. Add RDP rule to AD NSG
az network nsg rule create `
    --resource-group ha-multiregion-dev-primary-rg `
    --nsg-name ha-multiregion-dev-primary-vnet-ad-nsg `
    --name AllowRDP `
    --priority 1000 `
    --protocol Tcp `
    --destination-port-ranges 3389 `
    --access Allow `
    --direction Inbound

# 2. Create public IP for the VM
az network public-ip create `
    --resource-group ha-multiregion-dev-primary-rg `
    --name dc1-rdp-ip `
    --sku Standard `
    --allocation-method Static

# 3. Get the network interface name
$nicName = az vm show --resource-group ha-multiregion-dev-primary-rg --name ha-multiregion-primary-dc-1 --query "networkProfile.networkInterfaces[0].id" -o tsv | Split-Path -Leaf

# 4. Associate public IP to NIC
az network nic ip-config update `
    --resource-group ha-multiregion-dev-primary-rg `
    --nic-name $nicName `
    --name internal `
    --public-ip-address dc1-rdp-ip

# 5. Get the public IP address
az network public-ip show `
    --resource-group ha-multiregion-dev-primary-rg `
    --name dc1-rdp-ip `
    --query "ipAddress" -o tsv
```

---

## Option 3: Enable RDP for All VMs (via Terraform)

If you want to permanently enable RDP, you can modify the Terraform configuration:

### Add RDP Rule to NSGs

Edit `modules/networking/main.tf` and add RDP rules to each NSG:

```hcl
# Add to web NSG
security_rule {
  name                       = "AllowRDP"
  priority                   = 110
  direction                  = "Inbound"
  access                     = "Allow"
  protocol                   = "Tcp"
  source_port_range          = "*"
  destination_port_range    = "3389"
  source_address_prefix      = "Internet"  # Or "VirtualNetwork" for internal only
  destination_address_prefix = "*"
}
```

### Add Public IPs to VMs

You would need to modify the compute modules to add public IPs, but this is **not recommended** for security reasons.

---

## Recommended: Use Azure Bastion Instead

**Why Azure Bastion is better:**
- ✅ No public IPs needed
- ✅ No open ports to internet
- ✅ Encrypted connection
- ✅ Already configured and ready to use
- ✅ No additional cost for basic usage

**To use Azure Bastion:**
1. Go to Azure Portal → Virtual Machines
2. Select your VM
3. Click **Connect** → **Bastion**
4. Enter credentials:
   - Username: `azureadmin`
   - Password: `DevP@ssw0rd123!Complex`

---

## Security Best Practices

If you must enable RDP:

1. **Restrict Source IP**: Instead of `Internet`, use your specific IP:
   ```powershell
   --source-address-prefixes "YOUR_IP_ADDRESS/32"
   ```

2. **Use Azure Bastion**: It's already configured and more secure

3. **Disable RDP when not needed**: Remove the NSG rule after use

4. **Use Just-In-Time Access**: Enable JIT in Azure Security Center

---

## Quick RDP Enable Script

Save this as `enable-rdp.ps1`:

```powershell
# Enable RDP for a specific VM
param(
    [Parameter(Mandatory=$true)]
    [string]$VMName,
    
    [Parameter(Mandatory=$true)]
    [string]$ResourceGroup = "ha-multiregion-dev-primary-rg",
    
    [string]$SourceIP = "Internet"  # Or your specific IP
)

Write-Host "Enabling RDP for $VMName..." -ForegroundColor Cyan

# Get NSG name from VM's network interface
$vm = az vm show --resource-group $ResourceGroup --name $VMName --query "networkProfile.networkInterfaces[0].id" -o tsv
$nic = az network nic show --ids $vm --query "networkSecurityGroup.id" -o tsv
$nsgName = $nic | Split-Path -Leaf

Write-Host "NSG: $nsgName" -ForegroundColor Yellow

# Add RDP rule
az network nsg rule create `
    --resource-group $ResourceGroup `
    --nsg-name $nsgName `
    --name AllowRDP `
    --priority 1000 `
    --protocol Tcp `
    --destination-port-ranges 3389 `
    --access Allow `
    --direction Inbound `
    --source-address-prefixes $SourceIP

# Create and assign public IP
$publicIPName = "$VMName-rdp-ip"

az network public-ip create `
    --resource-group $ResourceGroup `
    --name $publicIPName `
    --sku Standard `
    --allocation-method Static

$nicName = $vm | Split-Path -Leaf
az network nic ip-config update `
    --resource-group $ResourceGroup `
    --nic-name $nicName `
    --name internal `
    --public-ip-address $publicIPName

# Get public IP
$publicIP = az network public-ip show `
    --resource-group $ResourceGroup `
    --name $publicIPName `
    --query "ipAddress" -o tsv

Write-Host "`nRDP Enabled!" -ForegroundColor Green
Write-Host "Public IP: $publicIP" -ForegroundColor Yellow
Write-Host "Username: azureadmin" -ForegroundColor Yellow
Write-Host "Password: DevP@ssw0rd123!Complex" -ForegroundColor Yellow
```

Usage:
```powershell
.\enable-rdp.ps1 -VMName "ha-multiregion-primary-dc-1"
```

---

## Troubleshooting

### Can't connect via RDP?

1. **Check NSG rule**: Verify the RDP rule exists and allows your IP
2. **Check Windows Firewall**: RDP might be blocked on the VM
   ```powershell
   # On the VM, run:
   Enable-NetFirewallRule -DisplayGroup "Remote Desktop"
   ```
3. **Check VM is running**: Ensure the VM is in "Running" state
4. **Check Public IP**: Verify the public IP is assigned and reachable

### Windows Firewall Blocking RDP?

Connect via Bastion first, then run:
```powershell
Enable-NetFirewallRule -DisplayGroup "Remote Desktop"
Set-NetFirewallRule -DisplayGroup "Remote Desktop" -Enabled True
```

