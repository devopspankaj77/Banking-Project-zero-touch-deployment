# Azure Front Door - global entry, WAF, backend = App Gateway
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

variable "name_prefix" { type = string }
variable "resource_group_name" { type = string }
variable "backend_host" { type = string } # App Gateway FQDN or custom
variable "tags" { type = map(string) }

resource "azurerm_cdn_frontdoor_profile" "fd" {
  name                = "fd-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  sku_name            = "Standard_AzureFrontDoor"
  tags                = var.tags
}

resource "azurerm_cdn_frontdoor_endpoint" "fd" {
  name                     = "fd-${var.name_prefix}-endpoint"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.fd.id
}

resource "azurerm_cdn_frontdoor_origin_group" "backend" {
  name                    = "backend-origin-group"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.fd.id
  load_balancing {
    sample_size                 = 4
    successful_samples_required = 2
  }
}

resource "azurerm_cdn_frontdoor_origin" "backend" {
  name                           = "appgw-origin"
  cdn_frontdoor_origin_group_id   = azurerm_cdn_frontdoor_origin_group.backend.id
  host_name                      = var.backend_host
  http_port                      = 80
  https_port                     = 443
  origin_host_header             = var.backend_host
  priority                       = 1
  weight                         = 1000
}

resource "azurerm_cdn_frontdoor_route" "default" {
  name                          = "default-route"
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.fd.id
  cdn_frontdoor_origin_group_id  = azurerm_cdn_frontdoor_origin_group.backend.id
  cdn_frontdoor_origin_ids      = [azurerm_cdn_frontdoor_origin.backend.id]
  supported_protocols            = ["Http", "Https"]
  patterns_to_match             = ["/*"]
  forwarding_protocol            = "HttpsOnly"
}

output "front_door_id" { value = azurerm_cdn_frontdoor_profile.fd.id }
output "frontend_endpoint_host_name" { value = azurerm_cdn_frontdoor_endpoint.fd.host_name }
