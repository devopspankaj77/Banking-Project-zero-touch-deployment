# Key Vault with private endpoint (endpoint and DNS in private-endpoints / networking)
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
    azuread = { source = "hashicorp/azuread", version = "~> 2.45" }
  }
}

variable "name_prefix" { type = string }
variable "environment" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "tags" { type = map(string) }

data "azuread_client_config" "current" {}





# resource "azurerm_key_vault" "kv" {
#   name                        = "kv-${var.name_prefix}-${var.environment}-${substr(md5(var.resource_group_name), 0, 6)}"
#   resource_group_name         = var.resource_group_name
#   location                    = var.location
#   tenant_id                   = data.azuread_client_config.current.tenant_id
#   sku_name                    = "standard"
#   soft_delete_retention_days  = 7
#   purge_protection_enabled    = false
#   enable_rbac_authorization   = true
#   tags                        = var.tags
# }

resource "azurerm_key_vault" "kv" {
  name                = "kv-${substr(var.name_prefix,0,6)}-${substr(var.environment,0,3)}-${substr(md5(var.resource_group_name),0,4)}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tenant_id           = data.azuread_client_config.current.tenant_id

  sku_name                   = "standard"
  purge_protection_enabled   = true
  soft_delete_retention_days = 7
  enable_rbac_authorization  = true

  tags = var.tags
}

output "key_vault_id" { value = azurerm_key_vault.kv.id }
output "key_vault_name" { value = azurerm_key_vault.kv.name }
output "vault_uri" { value = azurerm_key_vault.kv.vault_uri }
