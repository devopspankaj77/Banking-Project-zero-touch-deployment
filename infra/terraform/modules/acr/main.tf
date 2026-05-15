# Azure Container Registry - Premium for private endpoint
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

variable "name_prefix" { type = string }
variable "environment" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "tags" { type = map(string) }

locals {
  suffix = substr(md5(var.resource_group_name), 0, 6)
  name   = "acr${replace(var.name_prefix, "-", "")}${substr(var.environment, 0, 4)}${local.suffix}"
}

resource "azurerm_container_registry" "acr" {
  name                = local.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "Premium"
  admin_enabled       = false
  tags                = var.tags
}

output "acr_id" { value = azurerm_container_registry.acr.id }
output "acr_name" { value = azurerm_container_registry.acr.name }
output "acr_login_server" { value = azurerm_container_registry.acr.login_server }
