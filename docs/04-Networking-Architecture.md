# Networking Architecture
## Hub-and-Spoke, Private Endpoints, DNS, and Firewall

**Version:** 2.0

---

## 1. Topology Overview

- **Hub VNet** (connectivity subscription): Azure Firewall, Bastion, Private DNS zones (or DNS resolution for private links).
- **Spoke VNets** (workload subscription): One per environment (e.g. prod, nonprod); each contains AKS subnets, App Gateway, APIM, and a dedicated subnet for **private endpoints**.
- **Peering**: Hub ↔ Spoke (bidirectional or spoke→hub only); no spoke-to-spoke; traffic to internet and to Azure PaaS (via private link) can be forced through **Azure Firewall** in the hub.

---

## 2. Hub VNet Design

| Element | Specification |
|---------|---------------|
| Address space | 10.0.0.0/16 |
| Azure Firewall subnet | 10.0.0.0/26 (AzureFirewallSubnet) |
| Bastion subnet | 10.0.1.0/26 (AzureBastionSubnet) |
| Gateway subnet (optional) | 10.0.2.0/27 (VPN/ExpressRoute) |
| Shared / DMZ (optional) | 10.0.10.0/24 |

- **Azure Firewall**: Outbound traffic from spokes can use a default route (0.0.0.0/0) in spoke route tables → next hop Azure Firewall. Firewall rules allow required FQDN/ports (e.g. ACR, Microsoft endpoints, custom).
- **Bastion**: Deployed in AzureBastionSubnet; no public IP on Bastion host; RDP/SSH to VMs/jump boxes in spokes via private IP.

---

## 3. Spoke VNet Design (Example: Production)

| Subnet | CIDR | Delegation / Use |
|--------|------|-------------------|
| snet-aks-system | 10.1.0.0/20 | Microsoft.ContainerService/managedClusters (AKS system) |
| snet-aks-user | 10.1.16.0/20 | Microsoft.ContainerService/managedClusters (AKS user) |
| snet-appgw | 10.1.32.0/24 | Application Gateway |
| snet-apim | 10.1.33.0/24 | API Management (internal) |
| snet-private-endpoints | 10.1.48.0/24 | None; private endpoints for SQL, Redis, KV, Storage, ACR |

- **AKS**: Private cluster; API server private; node pools in snet-aks-system and snet-aks-user. Pod CIDR can be Azure CNI or overlay.
- **Private endpoints**: One NIC per PaaS resource (SQL, Redis, Key Vault, Storage Blob/File, ACR) in snet-private-endpoints; no NSG required on PE by default (optional restrict for Zero Trust).

---

## 4. Private DNS Zones

Link Private DNS zones to **both** hub and spoke VNets (or only spoke if all consumers are in spoke) so that resolution of PaaS hostnames returns private endpoint IPs.

| Azure service | Private DNS zone |
|---------------|------------------|
| Key Vault | privatelink.vaultcore.azure.net |
| Azure SQL | privatelink.database.windows.net |
| Redis | privatelink.redis.cache.windows.net |
| Blob Storage | privatelink.blob.core.windows.net |
| File Storage | privatelink.file.core.windows.net |
| ACR | privatelink.azurecr.io |
| APIM | privatelink.azure-api.net (if APIM has private endpoint) |

- **VNet link**: Create link from zone to hub and to each spoke that needs to resolve these names.
- **A record**: Created automatically when using Azure Private Link for the service (e.g. when creating private endpoint for Key Vault, the wizard can create the zone and A record).

---

## 5. Route Tables and Forced Tunneling (Optional)

- **Spoke route table** (e.g. associated to snet-aks-system, snet-aks-user):  
  - Default route 0.0.0.0/0 → Next hop: **Virtual appliance** (Azure Firewall private IP).  
  - This sends all outbound traffic from AKS nodes through the Firewall for inspection and allow/deny.
- **BGP** (with ExpressRoute) can propagate on-prem routes; ensure no conflict with 10.0.0.0/8 for hub/spoke.

---

## 6. NSG Strategy

- **Hub**: Restrict Azure Firewall subnet and Bastion subnet to required sources only (e.g. management subnet, Azure Bastion).
- **Spoke – AKS**: Allow required traffic between AKS subnets and to/from control plane; restrict 443 to AKS API if using authorized IPs.
- **Spoke – Private endpoints**: Optional NSG to allow only from AKS subnet and APIM subnet to private endpoint IPs on 443/1433/6379 etc.
- **Spoke – App Gateway / APIM**: Allow 65200-65535 for App Gateway health (Azure); allow backend traffic from App Gateway to AKS ingress or APIM.

---

## 7. Connectivity Summary

| From | To | Path |
|------|----|------|
| User | Front Door | Internet |
| Front Door | App Gateway | Azure backbone |
| App Gateway | APIM / Istio Ingress | Spoke (private) |
| AKS pods | SQL, Redis, KV, Storage, ACR | Private endpoints in spoke (Private DNS) |
| AKS egress | Internet (if allowed) | Azure Firewall (if forced tunneling) |
| Admin | Bastion | Hub → Spoke VM/jump (private) |

---

## 8. Terraform Alignment

- **Modules**: `networking/hub`, `networking/spoke`, `networking/private-dns`, `firewall`, `private-endpoints`.
- Hub creates VNet, subnets, Firewall, Bastion; spoke creates VNet, subnets, route table (optional), peering to hub.
- Private DNS zones and VNet links in `networking/private-dns` or `private-endpoints`; private endpoints in `private-endpoints` (per service: sql, redis, keyvault, storage, acr).
