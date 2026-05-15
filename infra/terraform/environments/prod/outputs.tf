output "aks_name" {
  description = "AKS cluster name"
  value       = module.aks.aks_name
}

output "acr_login_server" {
  description = "ACR login server for image pulls"
  value       = module.acr.acr_login_server
}

output "key_vault_name" {
  description = "Key Vault name"
  value       = module.key_vault.key_vault_name
}

output "sql_server_fqdn" {
  description = "Azure SQL server FQDN"
  value       = module.sql.sql_server_fqdn
}

output "redis_hostname" {
  description = "Redis hostname"
  value       = module.redis.redis_hostname
}

output "storage_account_name" {
  description = "Storage account name"
  value       = module.storage.storage_account_name
}

output "resource_group_name" {
  description = "Resource group name"
  value       = azurerm_resource_group.rg.name
}
