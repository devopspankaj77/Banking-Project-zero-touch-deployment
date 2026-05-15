variable "project" {
  description = "Project name (e.g. bankingplatform)"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "environment" {
  description = "Environment (hub, nonprod, staging, prod)"
  type        = string
}

variable "acr_sku" {
  description = "ACR SKU (Basic, Standard, Premium)"
  type        = string
  default     = "Standard"
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default     = {}
}

variable "name_prefix" {
  type = string
}

# variable "environment" {
#   type = string
# }

variable "resource_group_name" {
  type = string
}



variable "name_prefix" {
  type    = string
  default = "banking"
}

variable "environment" {
  type    = string
  default = "nonprod"
}

variable "project_name" {
  type    = string
  default = "banking-platform"
}

variable "location" {
  type    = string
  default = "East US"
}