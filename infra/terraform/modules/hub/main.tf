# Hub VNet and optional shared services
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

# variable "project" { type = string }
# variable "location" { type = string }
# variable "resource_group_name" { type = string }
# variable "hub_address_space" { type = string }
# variable "tags" { type = map(string) }

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub-${var.project}-${replace(var.location, " ", "")}"
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = [var.hub_address_space]
  tags                = var.tags
}

resource "azurerm_subnet" "gateway" {
  name                 = "snet-gateway"
  resource_group_name   = var.resource_group_name
  virtual_network_name  = azurerm_virtual_network.hub.name
  address_prefixes     = [cidrsubnet(var.hub_address_space, 4, 0)]
}

resource "azurerm_subnet" "shared" {
  name                 = "snet-shared"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [cidrsubnet(var.hub_address_space, 4, 1)]
}

output "hub_vnet_name" { value = azurerm_virtual_network.hub.name }
output "hub_vnet_id" { value = azurerm_virtual_network.hub.id }
output "hub_vnet_address_space" { value = azurerm_virtual_network.hub.address_space }
