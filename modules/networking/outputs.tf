output "vnet_id" {
  description = "Virtual network ID"
  value       = azurerm_virtual_network.main.id
}

output "vnet_name" {
  description = "Virtual network name"
  value       = azurerm_virtual_network.main.name
}

output "subnet_ids" {
  description = "Map of subnet IDs"
  value       = { for k, v in azurerm_subnet.subnets : k => v.id }
}

output "nsg_ids" {
  description = "Map of NSG IDs"
  value = {
    web      = azurerm_network_security_group.web.id
    business = azurerm_network_security_group.business.id
    data     = azurerm_network_security_group.data.id
    ad       = azurerm_network_security_group.ad.id
  }
}

