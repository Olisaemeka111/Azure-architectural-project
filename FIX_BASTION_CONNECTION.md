# Fix: Bastion Connection Error

## Error: "The target machine encountered an error and has closed the connection"

### Step 1: Check VM Status

1. Go to **Azure Portal** → **Virtual Machines**
2. Find: `ha-multiregion-primary-dc-1`
3. Check the **Status**:
   - Should be: **Running**
   - If **Stopped**: Click **Start**
   - If **Stopping/Starting**: Wait 2-3 minutes

### Step 2: Restart the VM (If Needed)

If VM is running but still can't connect:

1. Click on the VM
2. Click **Restart** (top menu)
3. Wait 2-3 minutes
4. Try connecting again

### Step 3: Check Bastion Status

1. Go to **Azure Portal** → **Bastions**
2. Find: `ha-multiregion-dev-primary-bastion`
3. Check if it shows **Running**
4. If not, restart it

### Step 4: Verify Network Connectivity

Run this in Azure Cloud Shell or your local PowerShell:

```powershell
# Check if VM is reachable
az vm show --resource-group ha-multiregion-dev-primary-rg --name ha-multiregion-primary-dc-1 --query "powerState" -o tsv

# Should show: VM running
```

### Step 5: Try Alternative Connection Method

If Bastion keeps failing, use **Serial Console**:

1. Go to VM → **Serial console** (left menu)
2. This gives you direct access without network

---

## Quick Fixes

### Fix 1: Restart VM
```powershell
az vm restart --resource-group ha-multiregion-dev-primary-rg --name ha-multiregion-primary-dc-1
```
Wait 2 minutes, then try Bastion again.

### Fix 2: Check VM Health
```powershell
az vm get-instance-view --resource-group ha-multiregion-dev-primary-rg --name ha-multiregion-primary-dc-1 --query "instanceView.statuses" -o table
```

### Fix 3: Enable RDP as Backup
If Bastion continues to fail, enable RDP (see RDP_STEPS.md)

---

## Common Causes

1. **VM is restarting** - Wait 2-3 minutes
2. **VM is stopped** - Start it from Azure Portal
3. **Bastion service issue** - Try again in a few minutes
4. **Network issue** - Check NSG rules
5. **VM crashed** - Restart the VM

---

## Still Not Working?

1. **Check Azure Service Health** - Portal → Service Health
2. **Try a different VM** - Test with another VM to isolate the issue
3. **Use Serial Console** - Direct access without network
4. **Enable RDP** - As a backup method

