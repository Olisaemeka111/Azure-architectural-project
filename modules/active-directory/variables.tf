variable "resource_group_name" {
  description = "Resource group name"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "ad_name_prefix" {
  description = "Prefix for AD VM names"
  type        = string
}

variable "vm_count" {
  description = "Number of domain controllers to create"
  type        = number
  default     = 2
}

variable "vm_size" {
  description = "Size of the domain controller VMs"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID for AD VM network interfaces"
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

variable "domain_name" {
  description = "Active Directory domain name"
  type        = string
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

