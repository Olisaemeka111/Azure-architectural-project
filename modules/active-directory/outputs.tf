output "vm_ids" {
  description = "IDs of the domain controller VMs"
  value       = azurerm_windows_virtual_machine.main[*].id
}

output "vm_names" {
  description = "Names of the domain controller VMs"
  value       = azurerm_windows_virtual_machine.main[*].name
}

output "nic_ids" {
  description = "IDs of the network interfaces"
  value       = azurerm_network_interface.main[*].id
}

output "private_ip_addresses" {
  description = "Private IP addresses of the domain controllers"
  value       = azurerm_network_interface.main[*].private_ip_address
}

output "availability_set_id" {
  description = "ID of the availability set"
  value       = azurerm_availability_set.main.id
}

