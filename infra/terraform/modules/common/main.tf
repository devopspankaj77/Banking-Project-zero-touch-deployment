# Common shared resources: RG, ACR, Key Vault
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.45"
    }
  }
}

# variable "project" { type = string }
# variable "location" { type = string }
# variable "environment" { type = string }
# variable "acr_sku" { type = string }
# variable "tags" { type = map(string) }

module "common" {
  source = "../../modules/common"

  name_prefix         = var.name_prefix
  environment         = var.environment
  resource_group_name = "rg-${var.project_name}-${var.environment}"
  location            = var.location
  tags                = local.common_tags
}

resource "azurerm_container_registry" "acr" {
  name                = "acr${replace(var.project, "-", "")}${substr(var.environment, 0, 4)}${substr(replace(var.location, " ", ""), 0, 3)}"
  resource_group_name = azurerm_resource_group.common.name
  location            = azurerm_resource_group.common.location
  sku                 = var.acr_sku
  admin_enabled       = false
  tags                = var.tags
}

resource "azurerm_key_vault" "kv" {
  name = "kv-${substr(var.name_prefix,0,6)}-${substr(var.environment,0,3)}-${substr(md5(var.resource_group_name),0,4)}"
  resource_group_name         = azurerm_resource_group.common.name
  location                    = azurerm_resource_group.common.location
  tenant_id                   = data.azuread_client_config.current.tenant_id
  sku_name                    = "standard"
  soft_delete_retention_days  = 7
  purge_protection_enabled    = false
  tags                        = var.tags
}

data "azuread_client_config" "current" {}

output "resource_group_name" { value = azurerm_resource_group.common.name }
output "resource_group_id" { value = azurerm_resource_group.common.id }
output "acr_name" { value = azurerm_container_registry.acr.name }
output "acr_login_server" { value = azurerm_container_registry.acr.login_server }
output "key_vault_name" { value = azurerm_key_vault.kv.name }
output "key_vault_id" { value = azurerm_key_vault.kv.id }
output "acr_id" { value = azurerm_container_registry.acr.id }
