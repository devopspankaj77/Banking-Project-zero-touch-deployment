# Security Architecture
## Zero Trust, Identity, Network, Data, and DevSecOps Controls

**Version:** 2.0

---

## 1. Zero Trust Principles Applied

| Principle | Implementation |
|-----------|----------------|
| **Verify explicitly** | Azure AD/Entra ID for users and apps; workload identity for AKS; no implicit trust. |
| **Least privilege** | RBAC at subscription, RG, and K8s; scoped Key Vault access; minimal firewall rules. |
| **Assume breach** | Micro-segmentation (NSGs, K8s network policy); mTLS between services; encryption at rest and in transit. |
| **Encryption** | TLS for all north-south; mTLS (Istio) east-west; Azure PaaS encryption at rest (default). |
| **Continuous monitoring** | Azure Monitor, Container Insights, Prometheus, audit logs; alerts on anomalies. |

---

## 2. Identity and Access

- **Azure AD / Entra ID**: All human and app access via Azure AD; MFA and conditional access for admin.
- **AKS**: Azure AD integration for cluster access; RBAC; **OIDC** for workload identity (pods use managed identity without secrets).
- **Key Vault access**: RBAC (Key Vault Secrets User/Officer); AKS pods use workload identity to read secrets; no Key Vault keys in Git or container images.
- **Git and pipelines**: Service principal or managed identity for Azure DevOps; GitHub OAuth or PAT with least scope; pipeline identity has only required ACR and Key Vault rights.

---

## 3. Network Security

- **No public PaaS**: Azure SQL, Redis, Key Vault, Storage, ACR exposed only via **private endpoints**; public network access disabled.
- **Private AKS**: AKS API server has no public FQDN (or authorized IP only); node pools have no public IPs.
- **Azure Firewall**: Outbound from spokes through Firewall; FQDN and application rules for allow-list (e.g. ACR, Windows Update, required APIs).
- **Bastion**: RDP/SSH via Bastion only; no direct RDP/SSH from internet to VMs.
- **Micro-segmentation**: NSGs on subnets; K8s NetworkPolicy (Calico/Azure) to restrict pod-to-pod and ingress/egress.

---

## 4. Data Security

- **Encryption in transit**: TLS 1.2+ for Front Door, App Gateway, APIM, Istio; mTLS between services inside mesh.
- **Encryption at rest**: Azure SQL, Redis, Storage, Key Vault use Microsoft-managed or customer-managed keys (CMK).
- **Secrets**: All secrets in Key Vault; CSI Secret Store or External Secrets Operator sync to K8s; rotation via Key Vault; no secrets in Git or image layers.
- **PII/classification**: Data classification and retention per policy; access logged and auditable.

---

## 5. Workload Security (AKS)

- **mTLS**: Istio PeerAuthentication STRICT in prod; DestinationRule ISTIO_MUTUAL for services.
- **Pod security**: Non-root containers; read-only root filesystem where possible; PSA (Restricted) or Gatekeeper to enforce.
- **Image security**: Only images from private ACR; Trivy (or equivalent) in pipeline; block deploy on CRITICAL/HIGH CVEs; no :latest in prod (Gatekeeper constraint).
- **Policy**: OPA Gatekeeper constraints (required labels, no privileged, no hostNetwork, etc.).

---

## 6. DevSecOps Security Controls

| Control | Tool / Place | Purpose |
|---------|--------------|---------|
| **SAST** | Azure DevOps / SonarQube / Checkmarx | Static code analysis in pipeline; fail on high/critical. |
| **DAST** | OWASP ZAP / Burp in pipeline or periodic | Dynamic scan of running app (staging). |
| **Container scan** | Trivy / Snyk | Scan image for CVEs; fail on CRITICAL/HIGH. |
| **Dependency scan** | npm audit / Snyk / Dependabot | Vulnerable dependencies; block or alert. |
| **Secrets detection** | Gitleaks / TruffleHog / Azure Repos scanning | No secrets in repo; fail pipeline. |
| **Policy enforcement** | Gatekeeper / Azure Policy for AKS | Enforce no :latest, required labels, no privileged. |
| **Infra compliance** | Terraform + Azure Policy | Drift detection; deny non-compliant resources. |

---

## 7. Monitoring and Response

- **Audit**: Azure Activity, Key Vault logs, AKS audit logs, SQL audit; sent to Log Analytics.
- **Alerts**: Azure Monitor alerts and/or Prometheus Alertmanager; severity-based routing (e.g. PagerDuty for critical).
- **Incident response**: Runbooks for rollback (Flagger), secret rotation, and security incidents; integrate with SIEM/SOAR as needed.

---

## 8. Compliance and Governance

- **Azure Policy**: Policies at management group or subscription (e.g. require private endpoint, require tags, allowed locations).
- **Tags**: Mandatory tags (Environment, CostCenter, Owner) for cost and governance.
- **CAF**: Landing zone governance and identity baseline as per CAF documentation.
