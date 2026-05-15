# Azure DevOps Pipelines

## Variable groups (Azure DevOps → Pipelines → Library)

- **banking-platform-shared**: `ACR_LOGIN_SERVER`, `ACR_SERVICE_CONNECTION`; optional: `SONAR_ORG`, `SONAR_PROJECT_KEY`, `SONAR_TOKEN`; for infra: `ARM_SERVICE_CONNECTION`, `TF_STATE_RG`, `TF_STATE_SA`
- **banking-platform-prod**: `RELEASE_TAG` (optional), prod service connection

## Pipeline summary

| Pipeline | File | Trigger | Purpose |
|----------|------|---------|---------|
| **Enterprise CI** | `azure-pipelines-ci-enterprise.yml` | Push/PR to main, develop | Build → Security (dep + secrets, optional SAST) → SBOM → Container (build, Trivy, image SBOM, push) → Publish |
| **Enterprise CD** | `azure-pipelines-cd-enterprise.yml` | Manual or pipeline resource | Prepare → NonProd → Staging (optional) → Production (approval) → Validate; GitOps (ArgoCD + Flagger) |
| **Infrastructure** | `azure-pipelines-infra.yml` | Push/PR to main (`infra/**`) | Terraform validate → plan → apply (prod, with approval) |
| Build & Scan (legacy) | `azure-pipelines-build-scan.yml` | Push to main/develop | Single-file CI: test, SBOM, container, Trivy, push |
| Release Prod (legacy) | `azure-pipelines-release-prod.yml` | Manual | Update prod overlay; ArgoCD + Flagger |

## Enterprise CI/CD (recommended)

The **enterprise** pipelines use reusable templates and follow a staged flow with quality gates.

### CI (`azure-pipelines-ci-enterprise.yml`)

1. **Build** – Restore, build, unit test (template: `templates/job-build-test.yml`).
2. **Security** – Dependency scan (npm audit), secrets scan (Gitleaks), optional SAST (SonarCloud) (template: `templates/job-security-scan.yml`). Quality gate: fail on high/critical dependencies when `failOnDependencyHigh: true`.
3. **SBOM** – CycloneDX app dependency SBOM per service (template: `templates/job-sbom.yml`).
4. **Container** – Matrix build per service: Docker build, Trivy scan (fail on HIGH/CRITICAL), image SBOM, push to ACR (template: `templates/steps-container-build-push.yml`).
5. **Publish** – Build summary artifact.

**Variable group:** `banking-platform-shared` (ACR_LOGIN_SERVER, ACR_SERVICE_CONNECTION; optional SONAR_ORG, SONAR_PROJECT_KEY for SAST).

### CD (`azure-pipelines-cd-enterprise.yml`)

1. **Prepare** – Set `imageTag` from `RELEASE_TAG` (when provided) or `Build.BuildId`.
2. **Deploy NonProd** – Update NonProd manifest in Git; ArgoCD syncs. Environment: `nonprod`.
3. **Deploy Staging** – Optional; runs when variable `DeployStaging` = true. Environment: `staging` (add approval in Azure DevOps if needed).
4. **Deploy Production** – Runs when `DeployProduction` = true. Environment: `production` (add approval). Updates prod overlay in Git; ArgoCD syncs; Flagger runs canary.
5. **Validate** – Optional smoke test placeholder.

**Environments:** Create `nonprod`, `staging`, `production`, and `infra-production` in Azure DevOps → Environments and configure approvals for staging/production as required.

### Infrastructure (`azure-pipelines-infra.yml`)

1. **Validate** – Terraform init (no backend), validate, fmt check.
2. **Plan** – Terraform init (with backend), plan; publish `tfplan` artifact.
3. **Apply** – (main only) Download plan, apply; uses environment `infra-production` for approval.

**Variable group:** `banking-platform-shared` should include ARM_SERVICE_CONNECTION, TF_STATE_RG, TF_STATE_SA (and backend container name/key if different).

### Templates (`pipelines/templates/`)

| File | Purpose |
|------|---------|
| `variables.yml` | Shared variable definitions (optional use) |
| `job-build-test.yml` | Build and unit test job |
| `job-security-scan.yml` | Dependency, secrets, optional SAST job |
| `job-sbom.yml` | App dependency SBOM (CycloneDX) job |
| `steps-container-build-push.yml` | Container build, Trivy, image SBOM, push (use with matrix) |

## SBOM (Software Bill of Materials)

Both the legacy and enterprise CI pipelines generate SBOMs:

- **App dependency SBOM**: CycloneDX JSON per Node.js app via `@cyclonedx/cyclonedx-npm`. Artifact: `sbom-app-dependencies` (folder with `*-dependencies-cyclonedx.json`).
- **Container image SBOM**: Trivy CycloneDX per image. Artifacts: `sbom-image-accounts-service`, `sbom-image-transactions-service`, `sbom-image-api-gateway`.

Use for compliance, vulnerability correlation, and dependency review.

## GitHub integration

- In Azure DevOps, add a **GitHub service connection** (OAuth or PAT).
- Create a pipeline and select the repo; choose the YAML file from `pipelines/`.
- For ArgoCD: point ArgoCD Application `repoURL` to your GitHub repo (e.g. `https://github.com/YOUR_ORG/banking-platform.git`).
