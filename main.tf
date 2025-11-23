provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
    virtual_machine {
      delete_os_disk_on_deletion     = true
      graceful_shutdown              = false
      skip_shutdown_and_force_delete = false
    }
  }
}

# Resource Groups
resource "azurerm_resource_group" "primary" {
  name     = "${var.project_name}-primary-rg"
  location = var.primary_region
  tags     = var.tags
}

resource "azurerm_resource_group" "secondary" {
  name     = "${var.project_name}-secondary-rg"
  location = var.secondary_region
  tags     = var.tags
}

# Cloud Witness Storage Account (in primary region)
resource "azurerm_storage_account" "cloud_witness" {
  name                     = "sqlwitness${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.primary.name
  location                 = azurerm_resource_group.primary.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"
  tags                     = var.tags
}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# Primary Region Networking
module "primary_network" {
  source              = "./modules/networking"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  vnet_name           = "${var.project_name}-primary-vnet"
  address_space       = var.primary_vnet_address_space
  subnets = {
    web = {
      name             = "web-subnet"
      address_prefixes = [var.primary_web_subnet]
    }
    business = {
      name             = "business-subnet"
      address_prefixes = [var.primary_business_subnet]
    }
    data = {
      name             = "data-subnet"
      address_prefixes = [var.primary_data_subnet]
    }
    bastion = {
      name             = "AzureBastionSubnet"
      address_prefixes = [var.primary_bastion_subnet]
    }
    ad = {
      name             = "ad-subnet"
      address_prefixes = [var.primary_ad_subnet]
    }
  }
  tags = var.tags
}

# Secondary Region Networking
module "secondary_network" {
  source              = "./modules/networking"
  resource_group_name = azurerm_resource_group.secondary.name
  location            = azurerm_resource_group.secondary.location
  vnet_name           = "${var.project_name}-secondary-vnet"
  address_space       = var.secondary_vnet_address_space
  subnets = {
    web = {
      name             = "web-subnet"
      address_prefixes = [var.secondary_web_subnet]
    }
    business = {
      name             = "business-subnet"
      address_prefixes = [var.secondary_business_subnet]
    }
    data = {
      name             = "data-subnet"
      address_prefixes = [var.secondary_data_subnet]
    }
    bastion = {
      name             = "AzureBastionSubnet"
      address_prefixes = [var.secondary_bastion_subnet]
    }
    ad = {
      name             = "ad-subnet"
      address_prefixes = [var.secondary_ad_subnet]
    }
  }
  tags = var.tags
}

# VNet Peering - Primary to Secondary
resource "azurerm_virtual_network_peering" "primary_to_secondary" {
  name                      = "primary-to-secondary"
  resource_group_name       = azurerm_resource_group.primary.name
  virtual_network_name      = module.primary_network.vnet_name
  remote_virtual_network_id = module.secondary_network.vnet_id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = false
}

# VNet Peering - Secondary to Primary
resource "azurerm_virtual_network_peering" "secondary_to_primary" {
  name                      = "secondary-to-primary"
  resource_group_name       = azurerm_resource_group.secondary.name
  virtual_network_name      = module.secondary_network.vnet_name
  remote_virtual_network_id = module.primary_network.vnet_id
  allow_forwarded_traffic   = true
  allow_gateway_transit     = false
  use_remote_gateways       = false
}

# Primary Region - Web Tier
module "primary_web_tier" {
  source              = "./modules/compute"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  vm_name_prefix      = "${var.project_name}-primary-web"
  vm_count            = var.web_tier_vm_count
  vm_size             = var.web_tier_vm_size
  subnet_id           = module.primary_network.subnet_ids["web"]
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  availability_set_name = "${var.project_name}-primary-web-avset"
  tags                = var.tags
}

# Primary Region - Business Tier
module "primary_business_tier" {
  source              = "./modules/compute"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  vm_name_prefix      = "${var.project_name}-primary-biz"
  vm_count            = var.business_tier_vm_count
  vm_size             = var.business_tier_vm_size
  subnet_id           = module.primary_network.subnet_ids["business"]
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  availability_set_name = "${var.project_name}-primary-biz-avset"
  tags                = var.tags
}

# Secondary Region - Web Tier
module "secondary_web_tier" {
  source              = "./modules/compute"
  resource_group_name = azurerm_resource_group.secondary.name
  location            = azurerm_resource_group.secondary.location
  vm_name_prefix      = "${var.project_name}-secondary-web"
  vm_count            = var.web_tier_vm_count
  vm_size             = var.web_tier_vm_size
  subnet_id           = module.secondary_network.subnet_ids["web"]
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  availability_set_name = "${var.project_name}-secondary-web-avset"
  tags                = var.tags
}

# Secondary Region - Business Tier
module "secondary_business_tier" {
  source              = "./modules/compute"
  resource_group_name = azurerm_resource_group.secondary.name
  location            = azurerm_resource_group.secondary.location
  vm_name_prefix      = "${var.project_name}-secondary-biz"
  vm_count            = var.business_tier_vm_count
  vm_size             = var.business_tier_vm_size
  subnet_id           = module.secondary_network.subnet_ids["business"]
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  availability_set_name = "${var.project_name}-secondary-biz-avset"
  tags                = var.tags
}

# Primary Region - Load Balancers
module "primary_web_lb" {
  source              = "./modules/load-balancer"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  lb_name             = "${var.project_name}-primary-web-lb"
  frontend_ip_name    = "web-frontend"
  backend_pool_name   = "web-backend"
  nic_ids             = module.primary_web_tier.nic_ids
  probe_port          = 80
  lb_rule_port        = 80
  tags                = var.tags
}

module "primary_business_lb" {
  source              = "./modules/load-balancer"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  lb_name             = "${var.project_name}-primary-biz-lb"
  frontend_ip_name    = "business-frontend"
  backend_pool_name   = "business-backend"
  nic_ids             = module.primary_business_tier.nic_ids
  probe_port          = 8080
  lb_rule_port        = 8080
  tags                = var.tags
}

# Secondary Region - Load Balancers
module "secondary_web_lb" {
  source              = "./modules/load-balancer"
  resource_group_name = azurerm_resource_group.secondary.name
  location            = azurerm_resource_group.secondary.location
  lb_name             = "${var.project_name}-secondary-web-lb"
  frontend_ip_name    = "web-frontend"
  backend_pool_name   = "web-backend"
  nic_ids             = module.secondary_web_tier.nic_ids
  probe_port          = 80
  lb_rule_port        = 80
  tags                = var.tags
}

module "secondary_business_lb" {
  source              = "./modules/load-balancer"
  resource_group_name = azurerm_resource_group.secondary.name
  location            = azurerm_resource_group.secondary.location
  lb_name             = "${var.project_name}-secondary-biz-lb"
  frontend_ip_name    = "business-frontend"
  backend_pool_name   = "business-backend"
  nic_ids             = module.secondary_business_tier.nic_ids
  probe_port          = 8080
  lb_rule_port        = 8080
  tags                = var.tags
}

# Primary Region - SQL Always On
module "primary_sql" {
  source              = "./modules/sql-alwayson"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  sql_name_prefix     = "${var.project_name}-primary-sql"
  vm_count            = 2
  vm_size             = var.sql_vm_size
  subnet_id           = module.primary_network.subnet_ids["data"]
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  sql_admin_password  = var.sql_admin_password
  availability_set_name = "${var.project_name}-primary-sql-avset"
  tags                = var.tags
}

# Secondary Region - SQL Always On
module "secondary_sql" {
  source              = "./modules/sql-alwayson"
  resource_group_name = azurerm_resource_group.secondary.name
  location            = azurerm_resource_group.secondary.location
  sql_name_prefix     = "${var.project_name}-secondary-sql"
  vm_count            = 2
  vm_size             = var.sql_vm_size
  subnet_id           = module.secondary_network.subnet_ids["data"]
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  sql_admin_password  = var.sql_admin_password
  availability_set_name = "${var.project_name}-secondary-sql-avset"
  tags                = var.tags
}

# Primary Region - Active Directory
module "primary_ad" {
  source              = "./modules/active-directory"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  ad_name_prefix      = "${var.project_name}-primary-dc"
  vm_count            = 2
  vm_size             = var.ad_vm_size
  subnet_id           = module.primary_network.subnet_ids["ad"]
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  domain_name         = var.domain_name
  availability_set_name = "${var.project_name}-primary-ad-avset"
  tags                = var.tags
}

# Secondary Region - Active Directory
module "secondary_ad" {
  source              = "./modules/active-directory"
  resource_group_name = azurerm_resource_group.secondary.name
  location            = azurerm_resource_group.secondary.location
  ad_name_prefix      = "${var.project_name}-secondary-dc"
  vm_count            = 2
  vm_size             = var.ad_vm_size
  subnet_id           = module.secondary_network.subnet_ids["ad"]
  admin_username      = var.admin_username
  admin_password      = var.admin_password
  domain_name         = var.domain_name
  availability_set_name = "${var.project_name}-secondary-ad-avset"
  tags                = var.tags
}

# Primary Region - Azure Bastion
module "primary_bastion" {
  source              = "./modules/bastion"
  resource_group_name = azurerm_resource_group.primary.name
  location            = azurerm_resource_group.primary.location
  bastion_name        = "${var.project_name}-primary-bastion"
  subnet_id           = module.primary_network.subnet_ids["bastion"]
  tags                = var.tags
}

# Secondary Region - Azure Bastion
module "secondary_bastion" {
  source              = "./modules/bastion"
  resource_group_name = azurerm_resource_group.secondary.name
  location            = azurerm_resource_group.secondary.location
  bastion_name        = "${var.project_name}-secondary-bastion"
  subnet_id           = module.secondary_network.subnet_ids["bastion"]
  tags                = var.tags
}

# Traffic Manager Profile
resource "azurerm_traffic_manager_profile" "main" {
  name                   = "${var.project_name}-tm-profile"
  resource_group_name    = azurerm_resource_group.primary.name
  traffic_routing_method = "Priority"

  dns_config {
    relative_name = "${var.project_name}-tm"
    ttl           = 30
  }

  monitor_config {
    protocol                     = "HTTP"
    port                         = 80
    path                         = "/"
    interval_in_seconds          = 30
    timeout_in_seconds           = 10
    tolerated_number_of_failures = 3
  }

  tags = var.tags
}

# Traffic Manager Endpoint - Primary Region
resource "azurerm_traffic_manager_azure_endpoint" "primary" {
  name               = "primary-endpoint"
  profile_id         = azurerm_traffic_manager_profile.main.id
  weight             = 100
  priority           = 1
  target_resource_id = module.primary_web_lb.public_ip_id
}

# Traffic Manager Endpoint - Secondary Region
resource "azurerm_traffic_manager_azure_endpoint" "secondary" {
  name               = "secondary-endpoint"
  profile_id         = azurerm_traffic_manager_profile.main.id
  weight             = 100
  priority           = 2
  target_resource_id = module.secondary_web_lb.public_ip_id
}

