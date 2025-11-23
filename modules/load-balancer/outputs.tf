output "lb_id" {
  description = "Load balancer ID"
  value       = azurerm_lb.main.id
}

output "public_ip_id" {
  description = "Public IP ID"
  value       = azurerm_public_ip.main.id
}

output "public_ip_address" {
  description = "Public IP address"
  value       = azurerm_public_ip.main.ip_address
}

output "backend_pool_id" {
  description = "Backend address pool ID"
  value       = azurerm_lb_backend_address_pool.main.id
}

output "frontend_ip_configuration" {
  description = "Frontend IP configuration"
  value       = azurerm_lb.main.frontend_ip_configuration
}

