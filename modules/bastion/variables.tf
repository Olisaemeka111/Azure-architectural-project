variable "resource_group_name" {
  description = "Resource group name"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "bastion_name" {
  description = "Name of the Azure Bastion host"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID for Azure Bastion (must be named AzureBastionSubnet)"
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

