output "hub_vnet_id" { value = module.hub_networking.vnet_id }
output "firewall_private_ip" { value = module.firewall.firewall_private_ip }
output "resource_group_name" { value = azurerm_resource_group.conn.name }
