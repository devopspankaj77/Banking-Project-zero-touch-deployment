# High-Level Architecture (HLD)
## Modern Digital Banking Platform on Azure

**Version:** 2.0  
**Aligns with:** Azure CAF, Azure WAF, Zero Trust

---

## 1. Executive Summary

The platform is a **multi-subscription landing zone** with **Hub-and-Spoke** networking. The **hub** provides shared connectivity (Azure Firewall, Bastion, Private DNS), and **spokes** host workload-specific resources: **Private AKS**, **Azure SQL**, **Redis**, **Storage**, **API Management**, and **Application Gateway with WAF**. **Azure Front Door** provides global entry and WAF. All PaaS services use **private endpoints** and **Private DNS zones**. Applications run on AKS with **Istio** (traffic, security, observability), **Helm** packaging, **ArgoCD** GitOps, and **Flagger** for canary and zero-touch deployment.

---

## 2. Design Principles (CAF / WAF / Zero Trust)

| Principle | Implementation |
|-----------|----------------|
| **CAF – Landing zone** | Management, connectivity (hub), and workload (spoke) subscriptions; governance via Azure Policy |
| **CAF – Identity** | Azure AD/Entra ID; workload identity; RBAC; no shared keys in Git |
| **WAF – Reliability** | Multi-region DR; health probes; autoscaling; canary rollback |
| **WAF – Security** | Zero Trust; private endpoints; mTLS; encryption at rest/transit; least privilege |
| **WAF – Cost** | Right-sizing; reserved capacity; tagging; cost management |
| **Zero Trust** | Verify explicitly; assume breach; least privilege; micro-segmentation (NSGs, Azure Firewall); encryption (TLS/mTLS); continuous monitoring |

---

## 3. Conceptual Architecture

```
                                    ┌─────────────────────────────────────────────────────────────┐
                                    │                    AZURE FRONT DOOR                         │
                                    │              (Global LB, WAF, TLS termination)                │
                                    └─────────────────────────────────┬───────────────────────────┘
                                                                       │
                                    ┌──────────────────────────────────▼──────────────────────────┐
                                    │              APPLICATION GATEWAY (per region)                  │
                                    │                    WAF, path-based routing                    │
                                    └──────────────────────────────────┬───────────────────────────┘
                                                                       │
         ┌─────────────────────────────────────────────────────────────┼─────────────────────────────────────────────────────────────┐
         │                         HUB VNET (Connectivity subscription)   │                                                             │
         │  ┌─────────────┐  ┌──────────────┐  ┌─────────────┐  ┌─────▼─────┐  ┌─────────────────┐  ┌─────────────────────────────┐  │
         │  │   Bastion    │  │ Azure        │  │ Private     │  │  APIM     │  │  App Gateway     │  │  Private DNS Zones          │  │
         │  │   (RDP/SSH)  │  │ Firewall     │  │ DNS Zones   │  │ (internal)│  │  (WAF)           │  │  (kv, sql, redis, blob...)   │  │
         │  └─────────────┘  └──────┬───────┘  └─────────────┘  └───────────┘  └─────────────────┘  └─────────────────────────────┘  │
         └──────────────────────────┼───────────────────────────────────────────────────────────────────────────────────────────────┘
                                    │
         ┌──────────────────────────┼───────────────────────────────────────────────────────────────────────────────────────────────┐
         │              SPOKE VNETs (Workload subscription – e.g. Production)                                                     │
         │  ┌───────────────────────▼───────────────────────┐  ┌──────────────────────────────────────────────────────────────────┐  │
         │  │  PRIVATE AKS (system + user node pools)        │  │  DATA & SHARED SERVICES (private endpoints)                     │  │
         │  │  - Istio (ingress, mTLS, observability)         │  │  - Azure SQL (private endpoint + Private DNS)                    │  │
         │  │  - ArgoCD (GitOps)                              │  │  - Redis Cache (private endpoint + Private DNS)                 │  │
         │  │  - Flagger (canary)                             │  │  - Storage Account (blob, file – private endpoints)             │  │
         │  │  - Banking workloads (Helm)                      │  │  - Key Vault (private endpoint + Private DNS)                     │  │
         │  │  - CSI Secret Store / ESO → Key Vault            │  │  - ACR (private endpoint + Private DNS)                          │  │
         │  └─────────────────────────────────────────────────┘  └──────────────────────────────────────────────────────────────────┘  │
         └────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 4. Component Map

| Layer | Components | Purpose |
|-------|-------------|---------|
| **Global / Edge** | Azure Front Door | Global LB, WAF, TLS, failover |
| **Regional entry** | Application Gateway | Regional WAF, path routing to APIM / AKS ingress |
| **API** | API Management (internal VNet) | API lifecycle, rate limiting, auth; backend: AKS services |
| **Connectivity (Hub)** | Azure Firewall | Outbound/inbound inspection; spoke default route |
| **Connectivity (Hub)** | Bastion | RDP/SSH to VMs/jump hosts; no public IPs |
| **Connectivity (Hub)** | Private DNS zones | Resolution for Key Vault, SQL, Redis, Storage, ACR, etc. |
| **Compute** | Private AKS | No public API; private node pools; Istio, ArgoCD, Flagger |
| **Data** | Azure SQL Database | Primary DB; geo-replication for DR |
| **Cache** | Azure Cache for Redis | Session/cache; geo-replication for DR |
| **Storage** | Storage accounts | Blob, file; private endpoints |
| **Secrets** | Key Vault | Certificates, secrets; private endpoint; CSI/ESO integration |
| **Containers** | ACR | Container images; private endpoint |
| **Service mesh** | Istio | Traffic, mTLS, observability |
| **GitOps** | ArgoCD | Sync from Git (Helm/Kustomize) to AKS |
| **Progressive delivery** | Flagger | Canary; automated rollback on quality gates |
| **CI/CD** | Azure DevOps | Build, test, scan, push images; update Git for ArgoCD |

---

## 5. Key Flows

### 5.1 User request (simplified)

1. User → **Front Door** (WAF) → **Application Gateway** (WAF) → **APIM** or **Istio Ingress** → **AKS services** (Istio mTLS).
2. Services use **Key Vault** (via private endpoint), **Azure SQL**, **Redis**, **Storage** via **private endpoints** and **Private DNS**.

### 5.2 Zero-touch deployment

1. Developer pushes to **GitHub** → **Azure DevOps** pipeline: build, test, SAST/DAST, container build, Trivy scan, push to **ACR**.
2. Pipeline (or ArgoCD Image Updater) updates **image tags in Git** (e.g. Helm values in deploy repo).
3. **ArgoCD** syncs **Helm** manifests to AKS.
4. **Flagger** runs **canary**: traffic shift + analysis (success rate, latency). Pass → promote; fail → **auto rollback**.

### 5.3 Security (Zero Trust)

- **Identity**: Azure AD for users and workload identity for pods; no secrets in Git.
- **Network**: Private endpoints; no public PaaS endpoints; egress via **Azure Firewall**; **Bastion** for admin.
- **Data**: Encryption in transit (TLS/mTLS) and at rest; Key Vault for secrets/certs.
- **Workload**: mTLS between services (Istio); policy (Gatekeeper/OPA); container and dependency scanning in pipeline.

---

## 6. Multi-Subscription (CAF Landing Zone)

| Subscription | Purpose | Typical contents |
|--------------|---------|-------------------|
| **Management** | Management and monitoring | Log Analytics, Automation, optional management AKS |
| **Connectivity** | Hub | Hub VNet, Azure Firewall, Bastion, Private DNS zones, optional shared APIM/App Gateway |
| **Workload (e.g. Prod)** | Spoke workloads | Spoke VNet, Private AKS, SQL, Redis, Storage, Key Vault, ACR (or shared in connectivity) |

Hub VNet is in connectivity subscription; spoke VNets are in workload subscription(s). VNet peering connects hub and spokes.

---

## 7. References

- LLD: `03-Low-Level-Architecture.md`
- Networking: `04-Networking-Architecture.md`
- Security: `05-Security-Architecture.md`
- Azure CAF: https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/
- Azure WAF: https://learn.microsoft.com/en-us/azure/well-architected/
