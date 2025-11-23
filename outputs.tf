output "traffic_manager_fqdn" {
  description = "Traffic Manager FQDN"
  value       = azurerm_traffic_manager_profile.main.fqdn
}

output "primary_vnet_id" {
  description = "Primary VNet ID"
  value       = module.primary_network.vnet_id
}

output "secondary_vnet_id" {
  description = "Secondary VNet ID"
  value       = module.secondary_network.vnet_id
}

output "primary_web_lb_ip" {
  description = "Primary web load balancer public IP"
  value       = module.primary_web_lb.public_ip_address
}

output "secondary_web_lb_ip" {
  description = "Secondary web load balancer public IP"
  value       = module.secondary_web_lb.public_ip_address
}

output "primary_bastion_fqdn" {
  description = "Primary Bastion FQDN"
  value       = module.primary_bastion.bastion_fqdn
}

output "secondary_bastion_fqdn" {
  description = "Secondary Bastion FQDN"
  value       = module.secondary_bastion.bastion_fqdn
}

output "cloud_witness_storage_account" {
  description = "Cloud Witness storage account name"
  value       = azurerm_storage_account.cloud_witness.name
}

output "primary_sql_vm_names" {
  description = "Primary SQL Server VM names"
  value       = module.primary_sql.vm_names
}

output "secondary_sql_vm_names" {
  description = "Secondary SQL Server VM names"
  value       = module.secondary_sql.vm_names
}

output "primary_ad_vm_names" {
  description = "Primary Active Directory VM names"
  value       = module.primary_ad.vm_names
}

output "secondary_ad_vm_names" {
  description = "Secondary Active Directory VM names"
  value       = module.secondary_ad.vm_names
}

output "primary_sql_lb_ip" {
  description = "Primary SQL load balancer frontend IP"
  value       = module.primary_sql.lb_frontend_ip
}

output "secondary_sql_lb_ip" {
  description = "Secondary SQL load balancer frontend IP"
  value       = module.secondary_sql.lb_frontend_ip
}

