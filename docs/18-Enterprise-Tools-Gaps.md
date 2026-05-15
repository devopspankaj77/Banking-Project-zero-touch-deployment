# Enterprise Tools Not Used (or Underused) in This Project

This document lists tools and capabilities that are **not used** or only **partially used** in the current setup but are commonly expected at enterprise level. Use it as a gap list and prioritization guide.

---

## 1. Secrets and certificates

| Tool / Capability | Status | Recommendation |
|-------------------|--------|----------------|
| **External Secrets Operator (ESO)** or **CSI Secret Store** | Only a template/comment in `deploy/devsecops/external-secrets-template.yaml`; no install or ClusterSecretStore. | Add ESO (or CSI driver) via Argo CD/Flux; define ClusterSecretStore for Azure Key Vault and at least one ExternalSecret (e.g. DB credentials) so apps never read secrets from Git. |
| **cert-manager** | Mentioned in docs for TLS; no cert-manager install or Certificate CRs. | Install cert-manager; add Certificate(s) for Istio/Linkerd ingress or API Gateway TLS; use Let’s Encrypt or private CA. |
| **Sealed Secrets** | Not used. | Optional: use if you must store encrypted secrets in Git and avoid a secret backend (weaker than ESO/Key Vault for enterprise). |

---

## 2. Policy and compliance

| Tool / Capability | Status | Recommendation |
|-------------------|--------|----------------|
| **Gatekeeper controller** | ConstraintTemplates and Constraints exist in `deploy/devsecops/`; **Gatekeeper install** is not in Argo CD (only the policies are synced to `gatekeeper-system`). | Add an Argo CD Application (or HelmRelease) that installs Gatekeeper into `gatekeeper-system`; then the existing constraints apply. |
| **Azure Policy** (for AKS / Azure) | Referenced in docs; no policy definitions or assignments in Terraform. | Add Azure Policy definitions (e.g. require tags, allowed regions, deny public IPs) and assignments in Terraform or a dedicated policy repo. |
| **Pod Security Standards (PSS)** / **Pod Security Admission** | Not enforced in the Helm chart (no `securityContext` or admission config). | Set PSS to restricted (or baseline) on the namespace; add `securityContext` (runAsNonRoot, readOnlyRootFilesystem where possible) in chart templates. |
| **CIS / compliance baseline** | No automated baseline (e.g. CIS AKS). | Run CIS AKS benchmark (manual or automation) and fix findings; optionally enforce with Azure Policy or Gatekeeper. |

---

## 3. Runtime and image security

| Tool / Capability | Status | Recommendation |
|-------------------|--------|----------------|
| **Falco** (or similar runtime security) | Not used. | Deploy Falco (or Azure Defender for Kubernetes) for runtime threat detection and alerting. |
| **Image signing (Cosign / Notation)** | Mentioned in LLD; not in pipeline or ACR. | Sign images with Cosign or Notation in the pipeline; configure ACR to verify signatures (content trust) so only signed images can be pulled. |
| **SBOM generation and storage** | Trivy can output SBOM; no storage or dependency tracking. | Generate SBOM in pipeline (e.g. Trivy, Syft); store in artifact repo or feed a tool (e.g. Dependency-Track) for vulnerability tracking. |
| **DAST** | Referenced in DevSecOps doc; not in pipeline. | Add a DAST step (e.g. OWASP ZAP, Burp) against a deployed staging environment (or in pipeline with a short-lived env). |

---

## 4. Backup and disaster recovery

| Tool / Capability | Status | Recommendation |
|-------------------|--------|----------------|
| **Velero** (or Azure Backup for AKS) | Not used. | Install Velero (or enable Azure Backup for AKS); back up cluster resources and optionally PVs; define schedules and test restore. |
| **Automated DR runbooks** | DR doc is high-level; no automated runbooks or playbooks. | Add runbooks (e.g. in a runbook repo or Azure Automation) for SQL/Redis failover, Front Door switchover, and AKS failover. |

---

## 5. Observability and cost

| Tool / Capability | Status | Recommendation |
|-------------------|--------|----------------|
| **Structured logging pipeline** | Container Insights / Log Analytics referenced; no Fluent Bit / logging sidecar or standard schema. | Standardize log format (e.g. JSON); use Fluent Bit or Azure Monitor agent to ship to Log Analytics; define retention and archive. |
| **Kubecost / OpenCost** | Not used. | Deploy Kubecost (or OpenCost) for cost visibility per namespace/label and to support FinOps. |
| **SLO/SLI and error budget** | Mentioned in monitoring doc; no SLO CRs or error-budget alerts. | Define SLOs (e.g. in Prometheus or Sloth); add error-budget burn-rate alerts and optionally link to Flagger or incident process. |

---

## 6. Identity and access

| Tool / Capability | Status | Recommendation |
|-------------------|--------|----------------|
| **Workload Identity (federated identity)** | AKS OIDC in Terraform; no pod-level workload identity examples. | Use Azure AD Workload Identity (or pod identity) for pods that call Azure APIs (e.g. Key Vault, Storage); add example ServiceAccount and binding in chart or docs. |
| **RBAC and Argo CD / Flux RBAC** | Argo CD projects mentioned; no concrete RBAC YAML. | Document and apply RBAC for Argo CD (or Flux) so teams have least-privilege access; same for AKS RBAC and namespaces. |

---

## 7. API and application lifecycle

| Tool / Capability | Status | Recommendation |
|-------------------|--------|----------------|
| **API design (OpenAPI)** | No OpenAPI specs or API versioning in repo. | Add OpenAPI specs for banking APIs; optionally use them with APIM and for contract tests. |
| **Database migrations (Flyway / Liquibase)** | No schema-as-code or migration tool. | Introduce Flyway, Liquibase, or similar; run migrations from pipeline or init job so DB schema is versioned and repeatable. |
| **Feature flags** | Not used. | Optional: integrate a feature-flag service (e.g. LaunchDarkly, Unleashed) for gradual feature rollout and kill switches. |

---

## 8. Resilience and chaos

| Tool / Capability | Status | Recommendation |
|-------------------|--------|----------------|
| **Chaos engineering** | Not used. | Optional: introduce Chaos Mesh or Litmus; run controlled experiments (pod kill, network delay) in non-prod to validate resilience and runbooks. |

---

## 9. Platform and developer experience

| Tool / Capability | Status | Recommendation |
|-------------------|--------|----------------|
| **Internal developer platform (IDP)** | Not used. | Optional: add Backstage (or similar) as a catalog and self-service for apps, docs, and deployments. |
| **Dedicated ingress controller config** | Istio Gateway (and Linkerd + NGINX) referenced; no NGINX/Emissary Ingress manifests in repo. | If you standardize on NGINX (or Emissary), add Ingress/Helm values in repo and deploy via GitOps. |

---

## 10. Summary table

| Category           | Not used / weak tools                                      |
|--------------------|------------------------------------------------------------|
| Secrets/certs      | ESO/CSI, cert-manager, Sealed Secrets (optional)           |
| Policy             | Gatekeeper install, Azure Policy, PSS, CIS baseline       |
| Runtime/image      | Falco, image signing, SBOM storage, DAST                  |
| Backup/DR          | Velero (or Azure Backup), automated runbooks              |
| Observability/cost | Logging pipeline, Kubecost/OpenCost, SLO/error budget     |
| Identity           | Workload identity examples, RBAC definitions              |
| API/app            | OpenAPI, DB migrations, feature flags (optional)           |
| Resilience         | Chaos engineering (optional)                              |
| Platform           | IDP (e.g. Backstage), ingress controller manifests        |

Prioritize based on risk and compliance: typically **secrets (ESO/cert-manager)**, **Gatekeeper install**, **image signing**, and **backup (Velero)** first; then policy, runtime security, and observability/cost.
