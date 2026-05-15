# Private AKS cluster
terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 3.80" }
  }
}

variable "name_prefix" { type = string }
variable "environment" { type = string }
variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "system_subnet_id" { type = string }
variable "user_subnet_id" { type = string }
variable "log_analytics_workspace_id" { type = string }
variable "acr_id" { type = string }
variable "kubernetes_version" { type = string }
variable "system_node_count" { type = number; default = 2 }
variable "system_vm_size" { type = string; default = "Standard_D4s_v3" }
variable "tags" { type = map(string) }

locals {
  region_short = replace(replace(var.location, " ", ""), "australia", "au")
  cluster_name = "aks-${var.name_prefix}-${var.environment}-${local.region_short}"
}

resource "azurerm_kubernetes_cluster" "aks" {
  name                = local.cluster_name
  resource_group_name = var.resource_group_name
  location            = var.location
  dns_prefix          = local.cluster_name
  kubernetes_version  = var.kubernetes_version
  private_cluster_enabled = true
  api_server_authorized_ip_ranges = []

  default_node_pool {
    name                = "system"
    node_count          = var.system_node_count
    vm_size             = var.system_vm_size
    vnet_subnet_id      = var.system_subnet_id
    type                = "VirtualMachineScaleSets"
    enable_auto_scaling = true
    min_count           = 2
    max_count           = 5
  }

  identity {
    type = "SystemAssigned"
  }

  oms_agent {
    log_analytics_workspace_id = var.log_analytics_workspace_id
  }

  network_profile {
    network_plugin     = "azure"
    network_policy     = "azure"
    load_balancer_sku  = "standard"
    outbound_type      = "loadBalancer"
  }

  tags = var.tags
}

resource "azurerm_role_assignment" "aks_acr" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
}

output "aks_id" { value = azurerm_kubernetes_cluster.aks.id }
output "aks_name" { value = azurerm_kubernetes_cluster.aks.name }
output "aks_fqdn" { value = azurerm_kubernetes_cluster.aks.fqdn }
output "kube_config_raw" { value = azurerm_kubernetes_cluster.aks.kube_config_raw; sensitive = true }
output "oidc_issuer_url" { value = azurerm_kubernetes_cluster.aks.oidc_issuer_url }
