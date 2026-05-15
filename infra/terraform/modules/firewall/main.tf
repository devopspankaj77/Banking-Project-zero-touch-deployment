# Azure Firewall - Hub; default route from spokes optional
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

resource "azurerm_public_ip" "fw" {
  name                = "pip-${var.name_prefix}-fw"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_firewall" "fw" {
  name                = "afw-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku_name            = "AZFW_VNet"
  sku_tier            = "Standard"
  ip_configuration {
    name                 = "config"
    subnet_id            = var.subnet_id
    public_ip_address_id = azurerm_public_ip.fw.id
  }
  tags = var.tags
}

# Example: allow ACR and Azure APIs
resource "azurerm_firewall_application_rule_collection" "allow_azure" {
  name                = "allow-azure"
  azure_firewall_name = azurerm_firewall.fw.name
  resource_group_name = var.resource_group_name
  priority            = 100
  action              = "Allow"
  rule {
    name             = "allow-acr"
    source_addresses = ["*"]
    target_fqdns     = ["*.azurecr.io", "*.blob.core.windows.net"]
    protocol {
      port = "443"
      type = "Https"
    }
  }
}

resource "azurerm_firewall_network_rule_collection" "allow_dns" {
  name                = "allow-dns"
  azure_firewall_name = azurerm_firewall.fw.name
  resource_group_name = var.resource_group_name
  priority            = 100
  action              = "Allow"
  rule {
    name                  = "dns"
    source_addresses      = ["*"]
    destination_ports     = ["53"]
    destination_addresses = ["*"]
    protocols             = ["UDP", "TCP"]
  }
}

output "firewall_private_ip" { value = azurerm_firewall.fw.ip_configuration[0].private_ip_address }
output "firewall_id" { value = azurerm_firewall.fw.id }
