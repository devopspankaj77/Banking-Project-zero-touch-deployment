# Terraform Project Structure
## Modular IaC for Landing Zone and Workloads

**Version:** 2.0

---

## 1. Directory Layout

```
infra/terraform/
├── modules/
│   ├── networking/
│   │   ├── hub/                 # Hub VNet, subnets (Firewall, Bastion, Gateway)
│   │   ├── spoke/               # Spoke VNet, subnets (AKS, AppGW, APIM, PE)
│   │   ├── private-dns/         # Private DNS zones + VNet links
│   │   └── peering/             # VNet peering hub-spoke
│   ├── firewall/                # Azure Firewall, rules, route tables
│   ├── bastion/                 # Azure Bastion
│   ├── aks/                     # Private AKS, node pools, AAD integration
│   ├── key-vault/               # Key Vault, access policies, RBAC
│   ├── sql/                     # Azure SQL server + database, private endpoint
│   ├── redis/                   # Azure Cache for Redis, private endpoint
│   ├── storage/                 # Storage account, containers, private endpoint
│   ├── acr/                     # ACR, private endpoint
│   ├── private-endpoints/       # Generic private endpoint + DNS (or per-service)
│   ├── api-management/          # APIM (internal VNet), private endpoint
│   ├── application-gateway/     # App Gateway, WAF, backend pools
│   ├── front-door/              # Azure Front Door, WAF policy, backends
│   └── monitoring/              # Log Analytics, Container Insights, alerts
├── environments/
│   ├── connectivity/            # Hub: VNet, Firewall, Bastion, DNS
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── backend.tf
│   ├── prod/                    # Spoke prod: AKS, SQL, Redis, Storage, etc.
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── backend.tf
│   └── nonprod/
│       └── ...
└── README.md
```

---

## 2. Module Dependencies (Order)

1. **networking/hub** – Hub VNet, subnets (Firewall, Bastion).
2. **networking/spoke** – Spoke VNet, subnets (AKS, AppGW, APIM, private-endpoints).
3. **networking/peering** – Peering hub ↔ spoke (depends on hub + spoke).
4. **networking/private-dns** – Private DNS zones; VNet links to hub and spoke.
5. **firewall** – Azure Firewall in hub; route table in spoke (0.0.0.0/0 → Firewall).
6. **bastion** – Bastion in hub.
7. **key-vault** – Key Vault; private endpoint in spoke; DNS in private-dns.
8. **acr** – ACR; private endpoint; DNS.
9. **sql** – SQL server + DB; private endpoint; DNS.
10. **redis** – Redis; private endpoint; DNS.
11. **storage** – Storage account; private endpoints for blob/file; DNS.
12. **aks** – AKS in spoke subnets; identity; ACR pull; optional OMS (monitoring).
13. **api-management** – APIM in spoke snet-apim.
14. **application-gateway** – App Gateway in snet-appgw; backend = APIM or AKS ingress.
15. **front-door** – Front Door; backend = App Gateway (primary + secondary if DR).
16. **monitoring** – Log Analytics; diagnostic settings; Container Insights (AKS).

---

## 3. Backend and State

- **Backend**: Azure Storage (e.g. `azurerm` backend) with state file per environment (e.g. `conn.tfstate`, `prod.tfstate`).
- **State locking**: Use storage container with blob lease.
- **Sensitive outputs**: Mark as sensitive; use Key Vault or pipeline variables for passing between stages.

---

## 4. Variables and Outputs

- **Environments** pass `environment`, `location`, `project`, `address_spaces` into modules.
- **Outputs**: Hub VNet ID, Firewall private IP, AKS kube_config (sensitive), SQL FQDN, Redis host, Key Vault name, Storage name, etc. – for use by next layer (e.g. ArgoCD, pipelines, app config).

---

## 5. Private Endpoints Pattern

- Each PaaS module (key-vault, sql, redis, storage, acr) can create its own **private endpoint** in the spoke `snet-private-endpoints` and register in **private-dns** module (or a shared `private-endpoints` module that creates PE + DNS for all services).
- **Data source**: Use `data.azurerm_subnet.private_endpoints` in each module to get subnet ID.

---

## 6. Naming and CAF

- Use **locals** or **naming module** for consistent names: `rg-<env>-<workload>-<region>`, `vnet-hub-conn-eus`, etc., as per LLD (03-Low-Level-Architecture.md).
