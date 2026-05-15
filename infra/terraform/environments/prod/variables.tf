# ------------------------------------------------------------------------------
# Production environment variables
# Override via terraform.tfvars or TF_VAR_* (never commit secrets to Git)
# ------------------------------------------------------------------------------

variable "name_prefix" {
  description = "Short prefix for resource names (e.g. banking, acme)"
  type        = string
  default     = "banking"
}

variable "environment" {
  description = "Environment name (prod, staging, nonprod)"
  type        = string
  default     = "prod"
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "East US"
}

variable "address_space_spoke" {
  description = "CIDR for spoke VNet"
  type        = string
  default     = "10.1.0.0/16"
}

variable "kubernetes_version" {
  description = "AKS Kubernetes version"
  type        = string
  default     = "1.28"
}

variable "aks_system_node_count" {
  description = "Initial system node pool size"
  type        = number
  default     = 2
}

variable "aks_system_vm_size" {
  description = "VM size for AKS system pool"
  type        = string
  default     = "Standard_D4s_v3"
}

variable "sql_admin_login" {
  description = "Azure SQL administrator login (avoid 'admin')"
  type        = string
  default     = "sqladmin"
}

variable "sql_admin_password" {
  description = "Azure SQL administrator password"
  type        = string
  sensitive   = true
}

variable "sql_sku_name" {
  description = "Azure SQL database SKU (e.g. S0, S2, P1)"
  type        = string
  default     = "S2"
}

variable "redis_capacity" {
  description = "Redis cache capacity (0, 1, 2, ...)"
  type        = number
  default     = 1
}

variable "project_name" {
  description = "Project name for tags and naming"
  type        = string
  default     = "banking-platform"
}

variable "tags_extra" {
  description = "Additional tags for all resources"
  type        = map(string)
  default     = {}
}
