# Azure Bastion - RDP/SSH to VMs in spokes via hub
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

variable "name_prefix" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "subnet_id" { type = string }
variable "tags" { type = map(string) }

resource "azurerm_bastion_host" "bastion" {
  name                = "bastion-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  ip_configuration {
    name                 = "config"
    subnet_id            = var.subnet_id
    public_ip_address_id = azurerm_public_ip.bastion.id
  }
  tags = var.tags
}

resource "azurerm_public_ip" "bastion" {
  name                = "pip-${var.name_prefix}-bastion"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

output "bastion_id" { value = azurerm_bastion_host.bastion.id }
