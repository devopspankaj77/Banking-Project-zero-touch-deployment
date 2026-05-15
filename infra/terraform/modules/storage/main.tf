# Storage account - Blob; private endpoint in separate module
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
  name   = "st${replace(var.name_prefix, "-", "")}${substr(var.environment, 0, 4)}${local.suffix}"
}

resource "azurerm_storage_account" "st" {
  name                     = local.name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"
  tags                     = var.tags
}

resource "azurerm_storage_container" "blob" {
  name                  = "data"
  storage_account_name  = azurerm_storage_account.st.name
  container_access_type = "private"
}

output "storage_account_id" { value = azurerm_storage_account.st.id }
output "storage_account_name" { value = azurerm_storage_account.st.name }
output "primary_blob_endpoint" { value = azurerm_storage_account.st.primary_blob_endpoint }
