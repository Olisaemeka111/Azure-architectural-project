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
  name                = "${var.vm_name_prefix}-nic-${count.index + 1}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

# Virtual Machines
resource "azurerm_windows_virtual_machine" "main" {
  count               = var.vm_count
  name                = "${var.vm_name_prefix}-${count.index + 1}"
  computer_name       = "VM${substr(md5("${var.vm_name_prefix}-${count.index + 1}"), 0, 13)}"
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
    name                 = "${var.vm_name_prefix}-osdisk-${count.index + 1}"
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

