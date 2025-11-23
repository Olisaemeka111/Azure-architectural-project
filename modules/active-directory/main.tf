# Availability Set
resource "azurerm_availability_set" "main" {
  name                        = var.availability_set_name
  location                    = var.location
  resource_group_name         = var.resource_group_name
  platform_fault_domain_count = 2
  platform_update_domain_count = 5
  managed                     = true
  tags                        = var.tags
}

# Network Interfaces
resource "azurerm_network_interface" "main" {
  count               = var.vm_count
  name                = "${var.ad_name_prefix}-nic-${count.index + 1}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Static"
    private_ip_address            = cidrhost(data.azurerm_subnet.ad.address_prefixes[0], count.index + 10)
  }
}

data "azurerm_subnet" "ad" {
  name                 = split("/", var.subnet_id)[10]
  virtual_network_name = split("/", var.subnet_id)[8]
  resource_group_name  = var.resource_group_name
}

# Domain Controller Virtual Machines
resource "azurerm_windows_virtual_machine" "main" {
  count               = var.vm_count
  name                = "${var.ad_name_prefix}-${count.index + 1}"
  computer_name       = "DC${substr(md5("${var.ad_name_prefix}-${count.index + 1}"), 0, 13)}"
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = var.vm_size
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  availability_set_id = azurerm_availability_set.main.id
  tags                = var.tags

  network_interface_ids = [
    azurerm_network_interface.main[count.index].id
  ]

  os_disk {
    name                 = "${var.ad_name_prefix}-osdisk-${count.index + 1}"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-Datacenter"
    version   = "latest"
  }

  boot_diagnostics {
    storage_account_uri = null
  }
}

# Data Disk for NTDS
resource "azurerm_managed_disk" "ntds" {
  count                = var.vm_count
  name                 = "${var.ad_name_prefix}-ntds-${count.index + 1}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = 128
  tags                 = var.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "ntds" {
  count              = var.vm_count
  managed_disk_id    = azurerm_managed_disk.ntds[count.index].id
  virtual_machine_id = azurerm_windows_virtual_machine.main[count.index].id
  lun                = 0
  caching            = "None"
}

# VM Extension to prepare for AD DS
resource "azurerm_virtual_machine_extension" "prepare_ad" {
  count                = var.vm_count
  name                 = "PrepareAD"
  virtual_machine_id   = azurerm_windows_virtual_machine.main[count.index].id
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  settings = jsonencode({
    commandToExecute = "powershell.exe -ExecutionPolicy Unrestricted -Command \"Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools; Get-Disk | Where-Object PartitionStyle -eq 'RAW' | Initialize-Disk -PartitionStyle GPT -PassThru | New-Partition -AssignDriveLetter -UseMaximumSize | Format-Volume -FileSystem NTFS -NewFileSystemLabel 'NTDS' -Confirm:$false\""
  })

  tags = var.tags
}

