variable "resource_group_name" {
  description = "Resource group name"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "lb_name" {
  description = "Load balancer name"
  type        = string
}

variable "frontend_ip_name" {
  description = "Frontend IP configuration name"
  type        = string
}

variable "backend_pool_name" {
  description = "Backend address pool name"
  type        = string
}

variable "nic_ids" {
  description = "List of network interface IDs to add to backend pool"
  type        = list(string)
}

variable "probe_port" {
  description = "Port for health probe"
  type        = number
}

variable "lb_rule_port" {
  description = "Port for load balancing rule"
  type        = number
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

