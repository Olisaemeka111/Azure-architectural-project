variable "resource_group_name" {
  description = "Resource group name"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "sql_name_prefix" {
  description = "Prefix for SQL VM names"
  type        = string
}

variable "vm_count" {
  description = "Number of SQL VMs to create"
  type        = number
  default     = 2
}

variable "vm_size" {
  description = "Size of the SQL VMs"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID for SQL VM network interfaces"
  type        = string
}

variable "admin_username" {
  description = "Admin username for VMs"
  type        = string
}

variable "admin_password" {
  description = "Admin password for VMs"
  type        = string
  sensitive   = true
}

variable "sql_admin_password" {
  description = "SQL Server SA password"
  type        = string
  sensitive   = true
}

variable "availability_set_name" {
  description = "Name of the availability set"
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

