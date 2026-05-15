# API Management - internal VNet
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

variable "name_prefix" { type = string }
variable "environment" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "subnet_id" { type = string }
variable "tags" { type = map(string) }

locals {
  apim_name = "apim-${var.name_prefix}-${var.environment}"
}

resource "azurerm_api_management" "apim" {
  name                = local.apim_name
  resource_group_name = var.resource_group_name
  location            = var.location
  publisher_name      = "Banking Platform"
  publisher_email     = "platform@example.com"
  sku_name            = "Developer_1"
  tags                = var.tags
}

# Internal VNet integration requires Premium SKU; Developer_1 is external only.
# For internal: use sku_name = "Premium_1" and add virtual_network_configuration.
output "apim_id" { value = azurerm_api_management.apim.id }
output "apim_gateway_url" { value = azurerm_api_management.apim.gateway_url }
