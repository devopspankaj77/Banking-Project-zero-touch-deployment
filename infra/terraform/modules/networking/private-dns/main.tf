# Private DNS zones and VNet links (for Key Vault, SQL, Redis, Blob, ACR)
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

variable "resource_group_name" { type = string }
variable "vnet_ids" { type = list(string) }
variable "tags" { type = map(string) }

resource "azurerm_private_dns_zone" "vault" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone" "sql" {
  name                = "privatelink.database.windows.net"
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone" "redis" {
  name                = "privatelink.redis.cache.windows.net"
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone" "acr" {
  name                = "privatelink.azurecr.io"
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

locals {
  zones = [
    azurerm_private_dns_zone.vault.id,
    azurerm_private_dns_zone.sql.id,
    azurerm_private_dns_zone.redis.id,
    azurerm_private_dns_zone.blob.id,
    azurerm_private_dns_zone.acr.id,
  ]
}

resource "azurerm_private_dns_zone_virtual_network_link" "links" {
  for_each = toset(var.vnet_ids)
  name                  = "link-${md5(each.key)}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name  = azurerm_private_dns_zone.vault.name
  virtual_network_id    = each.key
  registration_enabled  = false
}
# Repeat for sql, redis, blob, acr - simplified: one zone link per vnet per zone
resource "azurerm_private_dns_zone_virtual_network_link" "sql" {
  for_each = toset(var.vnet_ids)
  name                  = "link-sql-${md5(each.key)}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name  = azurerm_private_dns_zone.sql.name
  virtual_network_id    = each.key
  registration_enabled  = false
}
resource "azurerm_private_dns_zone_virtual_network_link" "redis" {
  for_each = toset(var.vnet_ids)
  name                  = "link-redis-${md5(each.key)}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name  = azurerm_private_dns_zone.redis.name
  virtual_network_id    = each.key
  registration_enabled  = false
}
resource "azurerm_private_dns_zone_virtual_network_link" "blob" {
  for_each = toset(var.vnet_ids)
  name                  = "link-blob-${md5(each.key)}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name  = azurerm_private_dns_zone.blob.name
  virtual_network_id    = each.key
  registration_enabled  = false
}
resource "azurerm_private_dns_zone_virtual_network_link" "acr" {
  for_each = toset(var.vnet_ids)
  name                  = "link-acr-${md5(each.key)}"
  resource_group_name   = var.resource_group_name
  private_dns_zone_name  = azurerm_private_dns_zone.acr.name
  virtual_network_id    = each.key
  registration_enabled  = false
}

output "zone_vault_id" { value = azurerm_private_dns_zone.vault.id }
output "zone_sql_id" { value = azurerm_private_dns_zone.sql.id }
output "zone_redis_id" { value = azurerm_private_dns_zone.redis.id }
output "zone_blob_id" { value = azurerm_private_dns_zone.blob.id }
output "zone_acr_id" { value = azurerm_private_dns_zone.acr.id }
