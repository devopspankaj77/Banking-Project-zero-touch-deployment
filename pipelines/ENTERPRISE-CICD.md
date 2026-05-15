# Enterprise CI/CD – Overview

This folder contains **enterprise-grade** Azure DevOps pipelines with reusable templates, staged flows, quality gates, and environment-based approvals.

## Pipeline Layout

```
pipelines/
├── azure-pipelines-ci-enterprise.yml   # Main CI (build, security, SBOM, container)
├── azure-pipelines-cd-enterprise.yml   # CD (NonProd → Staging → Production)
├── azure-pipelines-infra.yml           # Terraform plan/apply
├── templates/
│   ├── variables.yml                  # Shared variables (optional)
│   ├── job-build-test.yml             # Build & unit test
│   ├── job-security-scan.yml          # Dependency, secrets, SAST
│   ├── job-sbom.yml                   # App SBOM (CycloneDX)
│   └── steps-container-build-push.yml # Container build, scan, SBOM, push
├── azure-pipelines-build-scan.yml     # Legacy single-file CI
└── azure-pipelines-release-prod.yml    # Legacy release
```

## CI Flow (Enterprise)

```
Build (test) → Security (npm audit, Gitleaks, optional Sonar) → SBOM → Container (matrix) → Publish
     ↓                    ↓                                      ↓
  Quality gate      Quality gate (fail on high)            Trivy gate (fail on HIGH/CRITICAL)
```

- **Quality gates:** Unit tests must pass; dependency scan can fail the pipeline when high/critical CVEs are found; Trivy fails on HIGH/CRITICAL in the image.
- **Parallelism:** Security and SBOM stages both depend only on Build, so they can run in parallel.
- **Artifacts:** Test results (if JUnit produced), SBOM app deps, SBOM per image, build summary.

## CD Flow (Enterprise)

```
Prepare (set imageTag) → Deploy NonProd → Deploy Staging → Deploy Production → Validate
                              ↓                  ↓                  ↓
                         (no approval)    (optional approval)   (approval gate)
                         Update Git       Update Git            Update Git
                         ArgoCD sync      ArgoCD sync           ArgoCD sync + Flagger canary
```

- **Environments:** Create in Azure DevOps → Pipelines → Environments: `nonprod`, `staging`, `production`. Add approvals on `staging` and `production` as required.
- **Variables:** Set `DeployStaging` and `DeployProduction` to `true` (e.g. at queue time or in variable group) to run those stages. For manual release, set `RELEASE_TAG` to the image tag to deploy.
- **GitOps:** CD only updates Git (Helm/Kustomize); ArgoCD syncs to the cluster; in prod, Flagger runs the canary.

## Infrastructure Flow

```
Validate (init, validate, fmt) → Plan (init+plan, publish tfplan) → Apply (download plan, apply)
                                                                           ↓
                                                                    Approval on env
                                                                    infra-production
```

- **Backend:** Terraform state in Azure Storage; set `TF_STATE_RG`, `TF_STATE_SA` (and key/container) in the variable group.
- **Apply** runs only on `main` and only after approval on the `infra-production` environment.

## Variable Groups

| Group | Variables |
|-------|-----------|
| **banking-platform-shared** | ACR_LOGIN_SERVER, ACR_SERVICE_CONNECTION; optional: SONAR_ORG, SONAR_PROJECT_KEY, SONAR_TOKEN; for infra: ARM_SERVICE_CONNECTION, TF_STATE_RG, TF_STATE_SA |
| **banking-platform-prod** | RELEASE_TAG (optional), any prod-specific secrets |

Link Key Vault to variable groups for secrets (e.g. SONAR_TOKEN, COSIGN private key).

## Enabling Optional Features

- **SAST:** In `job-security-scan.yml` parameters set `runSast: true` and add SonarCloud variable group.
- **Image signing:** In CI, set pipeline variable `SignImages` to `true` and configure COSIGN_* (or use the steps template parameter `signImages: true`).
- **Staging/Prod CD:** Set pipeline variables `DeployStaging` and `DeployProduction` to `true` when queueing the CD pipeline (or in variable group).

## Security Tools in CI

| Control | Tool | Stage | Fail pipeline |
|---------|------|--------|----------------|
| Dependency vulnerabilities | npm audit | Security | Yes (when failOnDependencyHigh: true) |
| Secrets in repo | Gitleaks | Security | No (optional: remove \|\| true to fail) |
| SAST | SonarCloud | Security | Per Sonar quality gate |
| Container vulnerabilities | Trivy | Container | Yes (CRITICAL/HIGH) |
