# Production workload – Spoke VNet, AKS, SQL, Redis, Storage, Key Vault, ACR, Monitoring
terraform {
  backend "azurerm" {}
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

provider "azurerm" {
  features {}
}

locals {
  tags = merge({
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }, var.tags_extra)
}

resource "azurerm_resource_group" "rg" {
  name     = "rg-${var.name_prefix}-${var.environment}-${replace(var.location, " ", "")}"
  location = var.location
  tags     = local.tags
}

module "spoke_networking" {
  source               = "../../modules/networking/spoke"
  name_prefix          = var.name_prefix
  environment          = var.environment
  resource_group_name  = azurerm_resource_group.rg.name
  location             = var.location
  address_space        = var.address_space_spoke
  tags                 = local.tags
}

module "monitoring" {
  source               = "../../modules/monitoring"
  name_prefix          = var.name_prefix
  environment          = var.environment
  resource_group_name  = azurerm_resource_group.rg.name
  location             = var.location
  tags                 = local.tags
}

module "acr" {
  source               = "../../modules/acr"
  name_prefix          = var.name_prefix
  environment          = var.environment
  resource_group_name  = azurerm_resource_group.rg.name
  location             = var.location
  tags                 = local.tags
}

module "key_vault" {
  source               = "../../modules/key-vault"
  name_prefix          = var.name_prefix
  environment          = var.environment
  resource_group_name  = azurerm_resource_group.rg.name
  location             = var.location
  tags                 = local.tags
}

module "sql" {
  source               = "../../modules/sql"
  name_prefix          = var.name_prefix
  environment          = var.environment
  resource_group_name  = azurerm_resource_group.rg.name
  location             = var.location
  sql_admin_login      = var.sql_admin_login
  sql_admin_password   = var.sql_admin_password
  sql_sku_name         = var.sql_sku_name
  tags                 = local.tags
}

module "redis" {
  source               = "../../modules/redis"
  name_prefix          = var.name_prefix
  environment          = var.environment
  resource_group_name  = azurerm_resource_group.rg.name
  location             = var.location
  tags                 = local.tags
}

module "storage" {
  source               = "../../modules/storage"
  name_prefix          = var.name_prefix
  environment          = var.environment
  resource_group_name  = azurerm_resource_group.rg.name
  location             = var.location
  tags                 = local.tags
}

module "aks" {
  source                       = "../../modules/aks"
  name_prefix                  = var.name_prefix
  environment                  = var.environment
  resource_group_name          = azurerm_resource_group.rg.name
  location                     = var.location
  system_subnet_id             = module.spoke_networking.subnet_aks_system_id
  user_subnet_id               = module.spoke_networking.subnet_aks_user_id
  log_analytics_workspace_id   = module.monitoring.log_analytics_workspace_id
  acr_id                       = module.acr.acr_id
  kubernetes_version           = var.kubernetes_version
  system_node_count            = var.aks_system_node_count
  system_vm_size               = var.aks_system_vm_size
  tags                         = local.tags
}
