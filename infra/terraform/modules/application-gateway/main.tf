# Application Gateway v2 with WAF
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

variable "name_prefix" { type = string }
variable "environment" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "subnet_id" { type = string }
variable "backend_address" { type = string } # e.g. Istio ingress or APIM private IP
variable "tags" { type = map(string) }

locals {
  region_short = replace(replace(var.location, " ", ""), "australia", "au")
  agw_name    = "agw-${var.name_prefix}-${var.environment}-${local.region_short}"
}

resource "azurerm_public_ip" "agw" {
  name                = "pip-${local.agw_name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_application_gateway" "agw" {
  name                = local.agw_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku {
    name     = "WAF_v2"
    tier     = "WAF_v2"
    capacity = 2
  }
  gateway_ip_configuration {
    name      = "gateway-ip"
    subnet_id = var.subnet_id
  }
  frontend_port {
    name = "http"
    port = 80
  }
  frontend_port {
    name = "https"
    port = 443
  }
  frontend_ip_configuration {
    name                 = "frontend"
    public_ip_address_id = azurerm_public_ip.agw.id
  }
  backend_address_pool {
    name = "backend-pool"
    backend_addresses {
      ip_address = var.backend_address
    }
  }
  backend_http_settings {
    name                  = "backend-http"
    cookie_based_affinity  = "Disabled"
    port                   = 80
    protocol               = "Http"
    request_timeout        = 60
  }
  http_listener {
    name                           = "http"
    frontend_ip_configuration_name  = "frontend"
    frontend_port_name              = "http"
    protocol                       = "Http"
  }
  request_routing_rule {
    name                       = "default"
    rule_type                  = "Basic"
    http_listener_name         = "http"
    backend_address_pool_name  = "backend-pool"
    backend_http_settings_name = "backend-http"
  }
  waf_configuration {
    enabled                  = true
    firewall_mode            = "Detection"
    rule_set_type            = "OWASP"
    rule_set_version         = "3.2"
  }
  tags = var.tags
}

output "agw_id" { value = azurerm_application_gateway.agw.id }
output "agw_name" { value = azurerm_application_gateway.agw.name }
output "frontend_public_ip" { value = azurerm_public_ip.agw.ip_address }
