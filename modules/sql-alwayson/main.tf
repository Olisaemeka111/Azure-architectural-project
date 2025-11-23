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
  name                = "${var.sql_name_prefix}-nic-${count.index + 1}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

# SQL Server Virtual Machines
resource "azurerm_windows_virtual_machine" "main" {
  count               = var.vm_count
  name                = "${var.sql_name_prefix}-${count.index + 1}"
  computer_name       = "SQL${substr(md5("${var.sql_name_prefix}-${count.index + 1}"), 0, 12)}"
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
    name                 = "${var.sql_name_prefix}-osdisk-${count.index + 1}"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_reference {
    publisher = "MicrosoftSQLServer"
    offer     = "sql2022-ws2022"
    sku       = "enterprise"
    version   = "latest"
  }

  boot_diagnostics {
    storage_account_uri = null
  }
}

# Data Disks for SQL Data
resource "azurerm_managed_disk" "data" {
  count                = var.vm_count
  name                 = "${var.sql_name_prefix}-datadisk-${count.index + 1}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = 512
  tags                 = var.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "data" {
  count              = var.vm_count
  managed_disk_id    = azurerm_managed_disk.data[count.index].id
  virtual_machine_id = azurerm_windows_virtual_machine.main[count.index].id
  lun                = 0
  caching            = "ReadOnly"
}

# Log Disks for SQL Logs
resource "azurerm_managed_disk" "log" {
  count                = var.vm_count
  name                 = "${var.sql_name_prefix}-logdisk-${count.index + 1}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = 256
  tags                 = var.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "log" {
  count              = var.vm_count
  managed_disk_id    = azurerm_managed_disk.log[count.index].id
  virtual_machine_id = azurerm_windows_virtual_machine.main[count.index].id
  lun                = 1
  caching            = "None"
}

# SQL VM Extension
resource "azurerm_mssql_virtual_machine" "main" {
  count                            = var.vm_count
  virtual_machine_id               = azurerm_windows_virtual_machine.main[count.index].id
  sql_license_type                 = "PAYG"
  sql_connectivity_port            = 1433
  sql_connectivity_type            = "PRIVATE"
  sql_connectivity_update_password = var.sql_admin_password
  sql_connectivity_update_username = "sa"

  storage_configuration {
    disk_type             = "NEW"
    storage_workload_type = "OLTP"

    data_settings {
      default_file_path = "F:\\Data"
      luns              = [0]
    }

    log_settings {
      default_file_path = "G:\\Log"
      luns              = [1]
    }
  }

  tags = var.tags
}

# Internal Load Balancer for SQL Listener
resource "azurerm_lb" "sql" {
  name                = "${var.sql_name_prefix}-lb"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"
  tags                = var.tags

  frontend_ip_configuration {
    name                          = "sql-frontend"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

# Backend Address Pool
resource "azurerm_lb_backend_address_pool" "sql" {
  name            = "sql-backend"
  loadbalancer_id = azurerm_lb.sql.id
}

# Health Probe
resource "azurerm_lb_probe" "sql" {
  name                = "sql-probe"
  loadbalancer_id     = azurerm_lb.sql.id
  protocol            = "Tcp"
  port                = 59999
  interval_in_seconds = 5
  number_of_probes    = 2
}

# Load Balancing Rule
resource "azurerm_lb_rule" "sql" {
  name                           = "sql-rule"
  loadbalancer_id                = azurerm_lb.sql.id
  protocol                       = "All"
  frontend_port                  = 0
  backend_port                   = 0
  frontend_ip_configuration_name = "sql-frontend"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.sql.id]
  probe_id                       = azurerm_lb_probe.sql.id
  enable_floating_ip             = true
}

# Associate NICs with Backend Pool
resource "azurerm_network_interface_backend_address_pool_association" "sql" {
  count                   = var.vm_count
  network_interface_id    = azurerm_network_interface.main[count.index].id
  ip_configuration_name   = "internal"
  backend_address_pool_id = azurerm_lb_backend_address_pool.sql.id
}

