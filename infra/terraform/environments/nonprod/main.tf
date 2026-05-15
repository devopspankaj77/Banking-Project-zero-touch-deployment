terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
  # backend "azurerm" {
    # Configure via backend config or env (TF_VAR_*)
    # resource_group_name  = "rg-tfstate"
    # storage_account_name = "sttfstate"
    # container_name       = "tfstate"
    # key                  = "banking-nonprod.tfstate"
  # }
}

provider "azurerm" {
  features {}
}

locals {
  project     = "bankingplatform"
  location    = "East US"
  environment = "nonprod"
  tags = {
    Project     = local.project
    Environment = local.environment
    ManagedBy   = "Terraform"
  }
}

module "common" {
  source       = "../../modules/common"
  project      = local.project
  location     = local.location
  environment  = "shared"
  acr_sku      = "Standard"
  tags         = local.tags
}

module "hub" {
  source               = "../../modules/hub"
  project              = local.project
  location             = local.location
  resource_group_name  = module.common.resource_group_name
  hub_address_space    = "10.0.0.0/16"
  tags                 = local.tags
}

module "spoke_nonprod" {
  source                 = "../../modules/spoke"
  project                = local.project
  location               = local.location
  environment            = local.environment
  resource_group_name    = module.common.resource_group_name
  spoke_address_space    = "10.1.0.0/16"
  hub_vnet_id            = module.hub.hub_vnet_id
  acr_id                 = module.common.acr_id
  kubernetes_version     = "1.28"
  tags                   = local.tags
}

output "acr_login_server" { value = module.common.acr_login_server }
output "aks_name_nonprod" { value = module.spoke_nonprod.aks_name }
