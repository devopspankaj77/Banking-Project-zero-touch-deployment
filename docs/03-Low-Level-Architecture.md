# Low-Level Architecture (LLD)
## Technical Specifications for Banking Platform

**Version:** 2.0  
**Depends on:** HLD (02-High-Level-Architecture.md)

---

## 1. Naming Conventions (CAF-aligned)

| Resource Type | Pattern | Example |
|---------------|---------|---------|
| Resource Group | `rg-<env>-<workload>-<region>` | `rg-prod-banking-eus` |
| VNet | `vnet-<env>-<workload>-<region>` | `vnet-hub-conn-eus` |
| Subnet | `snet-<purpose>` | `snet-aks-system`, `snet-azurefirewall` |
| AKS | `aks-<env>-<workload>-<region>` | `aks-prod-banking-eus` |
| Key Vault | `kv-<workload>-<env>-<suffix>` | `kv-banking-prod-abc12` |
| Azure SQL | `sql-<workload>-<env>-<region>` | `sql-banking-prod-eus` |
| Redis | `redis-<workload>-<env>-<region>` | `redis-banking-prod-eus` |
| Storage | `st<workload><env><suffix>` | `stbankingprodabc12` |
| ACR | `acr<workload><env><suffix>` | `acrbankingprodxyz` |
| APIM | `apim-<workload>-<env>` | `apim-banking-prod` |
| App Gateway | `agw-<workload>-<env>-<region>` | `agw-banking-prod-eus` |
| Private DNS Zone | `privatelink.<service>.azure.com` | (Azure standard) |

---

## 2. Network Specifications

### 2.1 Address Space (per environment)

| VNet | CIDR | Purpose |
|------|------|---------|
| Hub | 10.0.0.0/16 | Firewall, Bastion, DNS, shared subnets |
| Spoke (Prod) | 10.1.0.0/16 | AKS, data, APIM, App Gateway |
| Spoke (Non-Prod) | 10.2.0.0/16 | Non-prod AKS and data |

### 2.2 Hub Subnets

| Subnet | CIDR | Service |
|--------|------|---------|
| AzureFirewallSubnet | 10.0.0.0/26 | Azure Firewall |
| AzureBastionSubnet | 10.0.1.0/26 | Bastion |
| GatewaySubnet | 10.0.2.0/27 | VPN/ER (optional) |
| snet-shared | 10.0.10.0/24 | Shared services (optional) |

### 2.3 Spoke Subnets (e.g. Prod)

| Subnet | CIDR | Service / Delegation |
|--------|------|----------------------|
| snet-aks-system | 10.1.0.0/20 | AKS system node pool |
| snet-aks-user | 10.1.16.0/20 | AKS user node pool |
| snet-appgw | 10.1.32.0/24 | Application Gateway |
| snet-apim | 10.1.33.0/24 | API Management (internal) |
| snet-private-endpoints | 10.1.48.0/24 | Private endpoints (SQL, Redis, KV, Storage, ACR) |

### 2.4 Private Endpoints and DNS

- Each PaaS (SQL, Redis, Key Vault, Storage, ACR) has a **private endpoint** in `snet-private-endpoints`.
- **Private DNS zones** (e.g. `privatelink.vaultcore.azure.net`) linked to hub and spoke VNets; A record points to private endpoint IP.
- Spoke default route (0.0.0.0/0) → **Azure Firewall** in hub (optional; or NVA).

---

## 3. AKS Specification

- **Version**: 1.28+
- **API**: Private (no public FQDN); authorized IP ranges or disabled.
- **Node pools**: System pool (min 2, VM size e.g. Standard_D4s_v3); User pool with autoscaling.
- **Network**: Azure CNI or Azure CNI Overlay; network policy Azure or Calico.
- **Identity**: System-assigned MSI; OIDC for workload identity.
- **Add-ons**: Azure Monitor (Container Insights); no HTTP application routing (Istio used).
- **Ingress**: Istio Ingress Gateway; optional App Gateway as front with WAF.

---

## 4. Data and Shared Services

| Service | SKU / Tier | Private endpoint | DNS |
|---------|------------|------------------|-----|
| Azure SQL | Standard S2+ / Business Critical | Yes | privatelink.database.windows.net |
| Redis | Standard C1+ | Yes | privatelink.redis.cache.windows.net |
| Key Vault | Standard | Yes | privatelink.vaultcore.azure.net |
| Storage (Blob) | Standard LRS, private endpoint | Yes | privatelink.blob.core.windows.net |
| ACR | Premium (for private link) | Yes | privatelink.azurecr.io |

---

## 5. API Management and Application Gateway

- **APIM**: Internal VNet; deployed in spoke `snet-apim`; backend = Istio ingress or AKS services.
- **Application Gateway**: WAF v2; in `snet-appgw`; backend pool = APIM private IP or Istio ingress; TLS termination at App Gateway or APIM.
- **Front Door**: Backend = App Gateway (per region); WAF policy; custom domain and TLS.

---

## 6. Helm and Namespace Strategy

| Namespace | Purpose |
|-----------|---------|
| istio-system | Istio control plane and ingress gateway |
| argocd | ArgoCD |
| observability | Prometheus, Grafana, Tempo/Jaeger |
| banking | Banking microservices (accounts, transactions, api-gateway) |
| gatekeeper-system | OPA Gatekeeper (optional) |

Helm charts: one chart per application (or umbrella chart); values per environment (nonprod/prod).

---

## 7. GitOps and CI/CD

- **Git**: Single repo or split (app code vs. deploy); deploy repo contains Helm values and Kustomize/raw manifests.
- **ArgoCD**: Points to Git (branch/tag); path = Helm chart or Kustomize overlay; sync automated for non-prod; optional manual sync for prod.
- **Pipeline**: Build → test → SAST/DAST → container build → Trivy → push ACR → update Git (image tag) → ArgoCD syncs → Flagger canary in prod.

---

## 8. Flagger Canary (Summary)

- **Provider**: Istio.
- **Metrics**: Prometheus (request-success-rate ≥99%, request-duration p99 &lt; 500ms).
- **Steps**: 5% → 25% → 50% → 100%; interval 1m; threshold 5 failures = rollback.
- **Webhooks**: Optional smoke/smoke test URL.

---

## 9. Security (Summary)

- **mTLS**: Istio STRICT in prod; DestinationRule ISTIO_MUTUAL.
- **Secrets**: Key Vault → CSI Secret Store or External Secrets Operator → K8s Secrets.
- **Policy**: Gatekeeper constraints (e.g. no :latest tag; required labels).
- **Pipeline**: SAST (SonarQube/Checkmarx), DAST (optional), Trivy, dependency and secrets scanning.

---

## 10. References

- Networking: `04-Networking-Architecture.md`
- Security: `05-Security-Architecture.md`
- Terraform: `12-Terraform-Project-Structure.md`
