# Gap closure order (risk and compliance)

This document reflects the **suggested order** to close enterprise gaps and what was added to the repo.

## 1. ESO or CSI + cert-manager

**Done in repo:**

- **External Secrets Operator (ESO)**  
  - Argo CD apps: `deploy/argocd/apps/external-secrets.yaml` (ESO Helm install + `external-secrets-config` for ClusterSecretStore and ExternalSecrets).  
  - `deploy/secrets/`: ClusterSecretStore for Azure Key Vault, example ExternalSecrets for DB and Redis.  
  - See `deploy/secrets/README.md` for identity (workload identity or SP) and Key Vault setup.

- **cert-manager**  
  - Argo CD apps: `deploy/argocd/apps/cert-manager.yaml` (cert-manager Helm + `cert-manager-config`).  
  - `deploy/cert-manager/`: ClusterIssuers (Let’s Encrypt prod/staging, self-signed), example Certificate for ingress.  
  - See `deploy/cert-manager/README.md`.

**You do:** Configure Key Vault and identity for ESO; set issuer email and (if needed) ingress class in cert-manager.

---

## 2. Gatekeeper install

**Done in repo:**

- Argo CD app **gatekeeper-install**: `deploy/argocd/apps/gatekeeper-install.yaml` (Gatekeeper Helm in `gatekeeper-system`).  
- **devsecops-policies** app has sync-wave 1 so constraints apply after Gatekeeper.

**You do:** Ensure the app-of-apps includes `gatekeeper-install.yaml`; no extra steps if Argo CD syncs the apps directory.

---

## 3. Image signing

**Done in repo:**

- **Pipeline**: Optional Cosign step in `pipelines/azure-pipelines-build-scan.yml` (runs when `SignImages = true`).  
- **Doc**: `pipelines/IMAGE-SIGNING.md` (Cosign key/keyless, ACR content trust, Notation alternative).

**You do:** Add pipeline variables (e.g. `SignImages`, `COSIGN_PRIVATE_KEY` / `COSIGN_PASSWORD` or keyless); uncomment and adjust the `cosign sign` line; optionally enable ACR content trust or verification in deploy.

---

## 4. Velero (or Azure Backup)

**Done in repo:**

- Argo CD app **velero**: `deploy/argocd/apps/velero.yaml` (Velero Helm with Azure plugin; placeholder config).  
- `deploy/velero/`: README, example Schedule (daily, 7-day retention).  
- Optional second app for Velero Schedules (commented) once storage is configured.

**You do:** Create Azure storage account and container; set credentials (Secret or workload identity); set `resourceGroup`, `storageAccount`, `bucket` in Helm values; then enable the Schedules app or apply `schedule-daily.yaml`.

**Alternative:** Use **Azure Backup for AKS** (Terraform/portal) instead of or alongside Velero.

---

## 5. Policy, runtime security, observability/cost (as needed)

- **Azure Policy**: Add definitions and assignments in Terraform (not in repo yet).  
- **Falco**: Add Argo CD app or Helm install for Falco (or use Azure Defender for Kubernetes).  
- **Kubecost/OpenCost, SLO/error budget**: Add Helm/app and SLO CRs per observability roadmap.  
- See **docs/18-Enterprise-Tools-Gaps.md** for the full list and recommendations.

---

## Argo CD app order (sync-waves)

| Wave | App | Purpose |
|------|-----|--------|
| 0 | external-secrets, cert-manager, gatekeeper, istio (if used) | ESO, cert-manager, Gatekeeper, mesh |
| 1 | external-secrets-config, cert-manager-config, devsecops-policies | ClusterSecretStore/ExternalSecrets, issuers/certs, constraints |
| 2 | banking-apps-*, observability, flagger, velero | Apps, observability, canary, backup |

Ensure app-of-apps includes the new app files (`external-secrets.yaml`, `cert-manager.yaml`, `gatekeeper-install.yaml`, `velero.yaml`) so they are deployed in this order.
