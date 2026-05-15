# Cost Optimization
## Recommendations and Controls

**Version:** 2.0

---

## 1. Tagging and Governance

- **Mandatory tags**: `Environment`, `CostCenter`, `Owner`, `Project` on all resources. Use Azure Policy to enforce and inherit from RG.
- **Cost allocation**: Cost management + tags for reporting by environment, project, and team.
- **Budgets and alerts**: Azure Budgets per subscription or RG; alert at 80% and 100%.

---

## 2. Compute (AKS)

- **Right-size node pools**: Use appropriate VM SKUs (e.g. Standard_D4s_v3); avoid over-provisioning; scale down non-prod at night (e.g. cron or Azure Automation).
- **Cluster autoscaler**: Enable; set min/max to avoid runaway scale-out.
- **Reserved capacity**: 1- or 3-year reservation for production AKS nodes (and SQL, Redis) for discount.
- **Spot nodes**: For batch or non-critical workloads in non-prod to reduce cost (optional).

---

## 3. Data and Storage

- **Azure SQL**: Right-tier (e.g. S2 for non-prod, S4+ or Business Critical for prod); use serverless or pause for dev/test.
- **Redis**: Standard C0/C1 for non-prod; Premium for prod with geo-replication only if DR required.
- **Storage**: Standard LRS for non-critical; hot/cool tier; lifecycle policies to move old data to cool/archive; delete temporary blobs.

---

## 4. Networking

- **Data transfer**: Minimize cross-region and egress; keep traffic within region and use private endpoints to avoid data processing charges where applicable.
- **Azure Firewall**: Right-size; use standard tier if premium features not required; restrict rules to necessary FQDNs/IPs.
- **Front Door**: Optimize caching to reduce origin load and data transfer.

---

## 5. Monitoring and Logs

- **Log retention**: Reduce retention in Log Analytics for non-prod (e.g. 30 days); archive to Storage for long-term.
- **Sampling**: Application Insights sampling for high-volume apps to reduce ingestion cost.
- **Prometheus**: Limit retention and scrape frequency where acceptable.

---

## 6. CI/CD and DevSecOps

- **Pipeline agents**: Use Microsoft-hosted agents where possible; scale down self-hosted agents when idle.
- **ACR**: Delete unused images; use retention policy; standard tier for non-prod.

---

## 7. Summary

- Tag everything; set budgets and alerts.
- Right-size AKS, SQL, Redis, and Storage; use reservations for prod.
- Scale down or pause non-prod outside business hours.
- Optimize logging and monitoring retention and sampling.
