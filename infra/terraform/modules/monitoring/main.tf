# Log Analytics workspace; Container Insights for AKS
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
  region_short = replace(replace(var.location, " ", ""), "australia", "au")
  law_name     = "log-${var.name_prefix}-${var.environment}-${local.region_short}"
}

resource "azurerm_log_analytics_workspace" "law" {
  name                = local.law_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "PerGB2018"
  retention_in_days    = 30
  tags                = var.tags
}

output "log_analytics_workspace_id" { value = azurerm_log_analytics_workspace.law.id }
output "log_analytics_workspace_workspace_id" { value = azurerm_log_analytics_workspace.law.workspace_id }
