# DevSecOps Architecture
## CI/CD, Zero-Touch, Security Controls, and Pipeline Stages

**Version:** 2.0

---

## 1. Objectives

- **CI/CD**: Build, test, scan, containerize, and deploy via Azure DevOps (or GitHub Actions) with **zero-touch** production deployment.
- **Security in pipeline**: SAST, DAST, container scanning, dependency scanning, secrets detection, and policy enforcement before artifacts are promoted.
- **Infrastructure and application**: Terraform for infra; Helm/ArgoCD for application deployment; pipelines trigger infra and app updates from Git.

---

## 2. Pipeline Overview

```
  [GitHub] ──► [Azure DevOps]
                    │
                    ├─► Build (compile, unit test)
                    ├─► SAST (SonarQube / Checkmarx)
                    ├─► Dependency scan (npm audit / Snyk)
                    ├─► Secrets scan (Gitleaks)
                    ├─► Container build (Docker)
                    ├─► Container scan (Trivy) ──► Fail on CRITICAL/HIGH
                    ├─► Push to ACR
                    ├─► (Optional) DAST on staging
                    ├─► Update Git (image tag in Helm values / Kustomize)
                    └─► ArgoCD syncs ──► Flagger canary in prod (zero-touch)
```

---

## 3. Pipeline Stages (Detail)

| Stage | Steps | Failure action |
|-------|--------|-----------------|
| **Build** | Checkout, restore, build, unit test | Fail pipeline |
| **SAST** | SonarCloud / SonarQube / Checkmarx; quality gate | Fail or warn per policy |
| **Dependency** | npm audit, pip audit, or Snyk; report CVEs | Fail on critical/high |
| **Secrets** | Gitleaks, TruffleHog, or Azure Repos secret scan | Fail if secrets detected |
| **Container build** | Docker build per service; tag with build ID | Fail on build error |
| **Container scan** | Trivy image scan (CRITICAL/HIGH) | Fail pipeline |
| **Push** | Push to ACR (private endpoint); tag = build ID or semantic version | - |
| **Update Git** | Update deploy repo (Helm values or Kustomize image tag) | - |
| **Deploy (GitOps)** | ArgoCD auto-sync from Git; no pipeline “kubectl” in prod | ArgoCD sync |
| **Progressive delivery** | Flagger canary; promote or rollback by metrics | Auto rollback on failure |

---

## 4. Zero-Touch Deployment to Production

- **No manual approval** in the critical path for deploy. Production deploy = “update Git with new image tag” and let ArgoCD + Flagger handle the rest.
- **Quality gates**: Flagger analyzes request-success-rate and latency; canary fails → automatic rollback.
- **Optional**: Manual “release” gate (e.g. approve Git tag) before updating prod Helm values; after that, still zero-touch for apply and canary.

---

## 5. Infrastructure Pipeline

- **Terraform**: Separate pipeline or stage; `terraform plan` on PR; `terraform apply` on merge to main (or to infra branch). State in Azure Storage backend; use service connection with minimal permissions.
- **Scope**: Hub VNet, spoke VNets, Firewall, private endpoints, Private DNS, AKS, SQL, Redis, Storage, Key Vault, APIM, App Gateway (or split into smaller stacks).
- **Validation**: terraform validate, tfsec/checkov for policy; Azure Policy for ongoing compliance.

---

## 6. Application Deployment (GitOps)

- **Source of truth**: Git (GitHub); branch or tag for each environment.
- **ArgoCD**: Reads Helm chart path and values (or Kustomize overlay); syncs to AKS. Image tag comes from values (updated by pipeline or ArgoCD Image Updater).
- **Sync strategy**: Auto-sync for non-prod; optional manual sync or sync window for prod.

---

## 7. Security Tools Summary

| Control | Tool | When |
|---------|------|------|
| SAST | SonarQube, SonarCloud, Checkmarx | On every PR / push |
| DAST | OWASP ZAP, Burp | On deploy to staging or scheduled |
| Container scan | Trivy, Snyk Container | After Docker build |
| Dependency | npm audit, Snyk, Dependabot | On build |
| Secrets | Gitleaks, TruffleHog, Azure Repos | On commit / PR |
| Policy (K8s) | Gatekeeper | On apply (admission) |
| Policy (infra) | tfsec, checkov, Azure Policy | On plan / apply |

---

## 8. Variable and Secret Management

- **Pipeline secrets**: Azure DevOps variable groups (linked to Key Vault); no secrets in YAML.
- **Service connections**: Azure RM (service principal), ACR, GitHub; least privilege.
- **Rotation**: Key Vault secret rotation; pipeline and AKS (CSI/ESO) consume updated secrets.
