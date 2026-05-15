# Connectivity (Hub) - VNet, Firewall, Bastion, Private DNS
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
    Environment = "connectivity"
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }, var.tags_extra)
}

resource "azurerm_resource_group" "conn" {
  name     = "rg-${var.name_prefix}-connectivity-${replace(var.location, " ", "")}"
  location = var.location
  tags     = local.tags
}

module "hub_networking" {
  source               = "../../modules/networking/hub"
  name_prefix          = var.name_prefix
  resource_group_name  = azurerm_resource_group.conn.name
  location             = var.location
  address_space        = var.address_space_hub
  tags                 = local.tags
}

module "firewall" {
  source               = "../../modules/firewall"
  name_prefix          = var.name_prefix
  resource_group_name  = azurerm_resource_group.conn.name
  location             = var.location
  subnet_id            = module.hub_networking.subnet_firewall_id
  tags                 = local.tags
}

module "bastion" {
  source               = "../../modules/bastion"
  name_prefix          = var.name_prefix
  resource_group_name  = azurerm_resource_group.conn.name
  location             = var.location
  subnet_id            = module.hub_networking.subnet_bastion_id
  tags                 = local.tags
}

output "hub_vnet_id" { value = module.hub_networking.vnet_id }
output "firewall_private_ip" { value = module.firewall.firewall_private_ip }
