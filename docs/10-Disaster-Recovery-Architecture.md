# Disaster Recovery Architecture
## Multi-Region Failover for AKS and Data

**Version:** 2.0

---

## 1. Objectives

- **RTO (Recovery Time Objective)**: Target time to restore service (e.g. 4 hours for critical APIs).
- **RPO (Recovery Point Objective)**: Target data loss (e.g. 1 hour for SQL; 5 min for Redis).
- **Strategy**: **Active-Passive** or **Active-Active** (read-only secondary); failover triggered manually or by Front Door health probe.

---

## 2. Regional Topology

| Region | Role | Components |
|--------|------|-------------|
| **Primary (e.g. East US)** | Active | Hub + Spoke; AKS; SQL primary; Redis primary; Front Door primary backend |
| **Secondary (e.g. West US)** | Passive (DR) | Hub + Spoke; AKS (scaled down or minimal); SQL secondary (geo-replica); Redis (geo-replication); Front Door secondary backend |

- **Azure Front Door**: Two backends (Primary and Secondary); health probe; failover when primary unhealthy or manual switch.
- **DNS**: Front Door provides single global endpoint; no DNS failover needed for user-facing traffic.

---

## 3. AKS Disaster Recovery

- **Option A – Standby cluster**: Secondary region has AKS cluster; ArgoCD syncs same Git; on failover, scale up node pools and/or increase replicas; switch Front Door backend to secondary App Gateway.
- **Option B – Scale to zero**: Secondary AKS exists but node pool scaled to 0; on DR, scale up and let ArgoCD sync; longer RTO.
- **Option C – Multi-cluster ArgoCD**: ArgoCD in primary and secondary (or single ArgoCD with two cluster destinations); same Git source; secondary cluster always synced but minimal replicas.
- **Data**: AKS is stateless; state in SQL/Redis/Storage. No AKS-specific replication; only app and config from Git.

---

## 4. Azure SQL Database

- **Geo-replication**: Create secondary in West US; continuous copy; RPO ~ 5 sec; RTO = failover time (manual or automatic).
- **Failover**: Manual failover promotes secondary to primary; application connection string or Key Vault secret updated to new primary (or use failover group listener for transparent failover).
- **Backup**: Automated backups; LTR (Long-Term Retention) in secondary region for compliance.

---

## 5. Azure Cache for Redis

- **Geo-replication**: Redis Premium with geo-replication; secondary in West US; async replication; RPO in seconds.
- **Failover**: Manual failover to promote secondary; update app config (Redis host) via Key Vault or ConfigMap rollout.

---

## 6. Storage Accounts

- **GRS/RA-GRS**: Storage account with geo-redundant storage; read access to secondary for read-only DR.
- **Failover**: Account failover to secondary region (Microsoft or customer-initiated); app endpoints updated.

---

## 7. Key Vault and ACR

- **Key Vault**: Replicate secrets to secondary region Key Vault (script or pipeline); or use single Key Vault with availability in multiple regions (Key Vault is regional; replicate secrets to second KV).
- **ACR**: Geo-replication to secondary region ACR; AKS in secondary pulls from local ACR replica.

---

## 8. Runbooks

- **DR drill**: Periodic failover test (e.g. Front Door → secondary; validate SQL/Redis failover).
- **Runbook steps**: 1) Declare DR; 2) Failover SQL and Redis; 3) Update Key Vault/ConfigMap with new endpoints; 4) Scale up secondary AKS; 5) Switch Front Door to secondary; 6) Validate; 7) Communicate.

---

## 9. Terraform and DR

- **State**: Terraform state in primary region (e.g. Azure Storage); backup state to secondary region or use Terraform Cloud.
- **Infra in secondary**: Terraform module or workspace for secondary region (hub, spoke, AKS, private endpoints, SQL secondary, Redis geo-replica); apply on DR or keep minimal always-on.
