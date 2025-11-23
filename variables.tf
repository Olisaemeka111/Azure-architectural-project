variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "ha-multiregion"
}

variable "primary_region" {
  description = "Primary Azure region"
  type        = string
  default     = "East US"
}

variable "secondary_region" {
  description = "Secondary Azure region for DR"
  type        = string
  default     = "West US"
}

variable "primary_vnet_address_space" {
  description = "Address space for primary VNet"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "secondary_vnet_address_space" {
  description = "Address space for secondary VNet"
  type        = list(string)
  default     = ["10.1.0.0/16"]
}

variable "primary_web_subnet" {
  description = "Web tier subnet in primary region"
  type        = string
  default     = "10.0.1.0/24"
}

variable "primary_business_subnet" {
  description = "Business tier subnet in primary region"
  type        = string
  default     = "10.0.2.0/24"
}

variable "primary_data_subnet" {
  description = "Data tier subnet in primary region"
  type        = string
  default     = "10.0.3.0/24"
}

variable "primary_bastion_subnet" {
  description = "Bastion subnet in primary region"
  type        = string
  default     = "10.0.4.0/26"
}

variable "primary_ad_subnet" {
  description = "Active Directory subnet in primary region"
  type        = string
  default     = "10.0.5.0/24"
}

variable "secondary_web_subnet" {
  description = "Web tier subnet in secondary region"
  type        = string
  default     = "10.1.1.0/24"
}

variable "secondary_business_subnet" {
  description = "Business tier subnet in secondary region"
  type        = string
  default     = "10.1.2.0/24"
}

variable "secondary_data_subnet" {
  description = "Data tier subnet in secondary region"
  type        = string
  default     = "10.1.3.0/24"
}

variable "secondary_bastion_subnet" {
  description = "Bastion subnet in secondary region"
  type        = string
  default     = "10.1.4.0/26"
}

variable "secondary_ad_subnet" {
  description = "Active Directory subnet in secondary region"
  type        = string
  default     = "10.1.5.0/24"
}

variable "web_tier_vm_count" {
  description = "Number of VMs in web tier per region"
  type        = number
  default     = 3
}

variable "web_tier_vm_size" {
  description = "VM size for web tier"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "business_tier_vm_count" {
  description = "Number of VMs in business tier per region"
  type        = number
  default     = 3
}

variable "business_tier_vm_size" {
  description = "VM size for business tier"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "sql_vm_size" {
  description = "VM size for SQL servers"
  type        = string
  default     = "Standard_E4s_v3"
}

variable "ad_vm_size" {
  description = "VM size for Active Directory domain controllers"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "admin_username" {
  description = "Admin username for VMs"
  type        = string
  default     = "azureadmin"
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

variable "domain_name" {
  description = "Active Directory domain name"
  type        = string
  default     = "contoso.local"
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default = {
    Environment = "Production"
    ManagedBy   = "Terraform"
  }
}

