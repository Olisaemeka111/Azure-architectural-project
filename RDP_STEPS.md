# Step-by-Step: Enable RDP Access

## Step 1: Add RDP Rule to NSG

1. Go to Azure Portal
2. Search for: `ha-multiregion-dev-primary-vnet-ad-nsg`
3. Click **Inbound security rules**
4. Click **+ Add**
5. Fill in:
   - Name: `AllowRDP`
   - Priority: `1000`
   - Source: `Internet`
   - Destination port ranges: `3389`
   - Protocol: `TCP`
   - Action: `Allow`
6. Click **Add**

## Step 2: Create Public IP

1. Go to Azure Portal
2. Search for: **Public IP addresses**
3. Click **+ Create**
4. Fill in:
   - Name: `dc1-rdp-ip`
   - Resource group: `ha-multiregion-dev-primary-rg`
   - SKU: `Standard`
5. Click **Review + create** → **Create**

## Step 3: Assign Public IP to VM

1. Go to Virtual Machines
2. Click: `ha-multiregion-primary-dc-1`
3. Click **Networking** (left menu)
4. Click the network interface name
5. Click **IP configurations**
6. Click on `internal`
7. Under **Public IP address**, click **Associate**
8. Select: `dc1-rdp-ip`
9. Click **Save**

## Step 4: Get Public IP Address

1. Go back to Virtual Machines → `ha-multiregion-primary-dc-1`
2. Click **Networking**
3. Copy the **Public IP address** shown

## Step 5: Enable RDP in Windows Firewall

1. Connect via Azure Bastion (Connect → Bastion)
2. Open PowerShell as Administrator
3. Run:
   ```powershell
   Enable-NetFirewallRule -DisplayGroup "Remote Desktop"
   ```

## Step 6: Connect via RDP

1. Open Remote Desktop Connection (mstsc.exe)
2. Enter the Public IP from Step 4
3. Username: `azureadmin`
4. Password: `DevP@ssw0rd123!Complex`
5. Click **Connect**

