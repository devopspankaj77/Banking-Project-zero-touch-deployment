# Azure SQL server + database; private endpoint created separately
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

variable "name_prefix" { type = string }
variable "environment" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "sql_admin_login" { type = string }
variable "sql_admin_password" { type = string }
variable "sql_sku_name" { type = string; default = "S2" }
variable "tags" { type = map(string) }

locals {
  region_short = replace(replace(var.location, " ", ""), "australia", "au")
  server_name  = "sql-${var.name_prefix}-${var.environment}-${local.region_short}"
}

resource "azurerm_mssql_server" "sql" {
  name                         = local.server_name
  resource_group_name          = var.resource_group_name
  location                     = var.location
  version                      = "12.0"
  administrator_login          = var.sql_admin_login
  administrator_login_password = var.sql_admin_password
  minimum_tls_version          = "1.2"
  tags                         = var.tags
}

resource "azurerm_mssql_database" "db" {
  name           = "banking-db"
  server_id      = azurerm_mssql_server.sql.id
  collation      = "SQL_Latin1_General_CP1_CI_AS"
  max_size_gb    = 2
  sku_name       = var.sql_sku_name
  zone_redundant = false
  tags           = var.tags
}

resource "azurerm_mssql_firewall_rule" "disable_public" {
  name             = "AllowAllAzureIps"
  server_id        = azurerm_mssql_server.sql.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
  # In production: disable public network access and use private endpoint only
}

output "sql_server_id" { value = azurerm_mssql_server.sql.id }
output "sql_server_fqdn" { value = azurerm_mssql_server.sql.fully_qualified_domain_name }
output "database_name" { value = azurerm_mssql_database.db.name }
