# Azure Cache for Redis
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

variable "name_prefix" { type = string }
variable "environment" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "subnet_id" { type = string; default = "" }
variable "tags" { type = map(string) }

locals {
  region_short = replace(replace(var.location, " ", ""), "australia", "au")
  redis_name   = "redis-${var.name_prefix}-${var.environment}-${local.region_short}"
}

resource "azurerm_redis_cache" "redis" {
  name                = local.redis_name
  resource_group_name = var.resource_group_name
  location            = var.location
  capacity            = 1
  family              = "C"
  sku_name            = "Standard"
  enable_non_ssl_port = false
  minimum_tls_version = "1.2"
  tags                = var.tags
  # Premium with VNet: set subnet_id and sku_name = "Premium", family = "P"
}

output "redis_id" { value = azurerm_redis_cache.redis.id }
output "redis_hostname" { value = azurerm_redis_cache.redis.hostname }
output "redis_primary_key" { value = azurerm_redis_cache.redis.primary_access_key; sensitive = true }
