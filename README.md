

# Modern Digital Banking Platform on Microsoft Azure

Enterprise digital banking platform on Azure following **Azure CAF**, **Azure WAF**, **Zero Trust**, **Hub-and-Spoke** networking, **microservices** on **private AKS**, **DevSecOps**, **GitOps (ArgoCD)**, and **zero-touch** production with **Flagger** canary.

## Documentation

Full index: **[docs/00-README.md](docs/00-README.md)**

| # | Document | Description |
|---|----------|-------------|
| 01 | [Project Overview](docs/01-Project-Overview.md) | Purpose, CAF/WAF/Zero Trust, capabilities |
| 02 | [High-Level Architecture](docs/02-High-Level-Architecture.md) | HLD, component map, multi-subscription |
| 03 | [Low-Level Architecture](docs/03-Low-Level-Architecture.md) | LLD, naming, network, AKS, data |
| 04 | [Networking](docs/04-Networking-Architecture.md) | Hub-spoke, private endpoints, DNS, firewall |
| 05 | [Security](docs/05-Security-Architecture.md) | Zero Trust, identity, data, DevSecOps |
| 06 | [DevSecOps](docs/06-DevSecOps-Architecture.md) | CI/CD, SAST/DAST, scanning, policy |
| 07 | [GitOps Workflow](docs/07-GitOps-Workflow.md) | ArgoCD, sync strategy |
| 08 | [Progressive Delivery](docs/08-Progressive-Delivery-Architecture.md) | Flagger canary, quality gates, rollback |
| 09 | [Monitoring](docs/09-Monitoring-and-Observability.md) | Metrics, logs, tracing |
| 10 | [Disaster Recovery](docs/10-Disaster-Recovery-Architecture.md) | Multi-region, AKS, SQL, Redis |
| 11 | [Cost Optimization](docs/11-Cost-Optimization.md) | Tagging, right-sizing |
| 12 | [Terraform Structure](docs/12-Terraform-Project-Structure.md) | Modules, environments |
| 13 | [Helm Charts](docs/13-Helm-Charts-and-Templates.md) | Chart layout, values, Istio, canary |
| 14 | [ArgoCD Configuration](docs/14-ArgoCD-Configuration.md) | Applications, projects |
| 15 | [Flagger Configuration](docs/15-Flagger-Configuration.md) | Canary CRs, metrics |

## Repository Layout

```
├── docs/                     # Architecture (01–15) + legacy HLD/LLD
├── infra/terraform/          # Terraform modules and environments
│   ├── modules/              # hub, spoke, firewall, bastion, aks, key-vault,
│   │                         # sql, redis, storage, acr, application-gateway,
│   │                         # api-management, front-door, monitoring, private-dns
│   └── environments/        # connectivity (hub), prod, nonprod
├── charts/                   # Helm charts
│   └── banking-platform/    # Umbrella chart (services, Istio, canary)
├── deploy/                   # GitOps (ArgoCD) targets
│   ├── argocd/              # App-of-apps and applications
│   ├── base/                # Kustomize base
│   ├── overlays/            # nonprod, prod
│   ├── observability/       # Prometheus, Grafana, Tempo
│   ├── flagger/             # Flagger install
│   └── devsecops/           # Gatekeeper, secrets template
├── pipelines/                # Azure DevOps YAML
└── apps/                     # Microservices (accounts, transactions, api-gateway)
```

## Demo and deployment readiness

- **Infra**: Each Terraform environment has `variables.tf`, `terraform.tfvars.example`, and (where used) `outputs.tf`, `backend.tf.example`. Copy `terraform.tfvars.example` → `terraform.tfvars`, set secrets via `TF_VAR_*` or a secret store, then apply. See [infra/terraform/README.md](infra/terraform/README.md).
- **App**: The three services are **demo-ready** with mock accounts/transactions, a **landing page** at the API gateway root, and `/api/accounts`, `/api/transactions`. Run locally or deploy via Helm; see [apps/README.md](apps/README.md).

## Quick Start

### 1. Infrastructure (Terraform)

```bash
cd infra/terraform/environments/nonprod
terraform init
terraform plan
terraform apply
```

Configure Azure backend for state (see `infra/terraform/README.md`).

### 2. Install ArgoCD on AKS

```bash
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
# Apply app-of-apps (update repo URL first):
kubectl apply -f deploy/argocd/app-of-apps.yaml
```

### 3. Install Istio & Flagger

- Istio: use Istio operator or Helm (see ArgoCD app `deploy/argocd/apps/istio.yaml`).
- Flagger: `deploy/flagger/README.md`.

### 4. CI/CD (Azure DevOps)

- Create variable groups (see `pipelines/README.md`).
- Create pipelines from `pipelines/azure-pipelines-build-scan.yml` and `pipelines/azure-pipelines-release-prod.yml`.
- Connect GitHub repo and set `repoURL` in ArgoCD Applications to your GitHub repo.

### 5. Production Deployment (Zero-Touch)

1. Code merged to `main` → ADO builds, scans, pushes images to ACR.
2. Prod release pipeline (or ArgoCD Image Updater) updates image tags in `deploy/overlays/prod`.
3. ArgoCD syncs prod overlay to cluster.
4. **Flagger** runs canary: traffic 5% → 25% → 50% → 100% while checking **request-success-rate** and **request-duration**.
5. If metrics fail → **automatic rollback**; if they pass → full promotion. No manual approval in the critical path.

## Features

| Feature | Implementation |
|--------|----------------|
| **Hub & Spoke** | Terraform modules: hub VNet, spoke VNet + AKS, peering |
| **ArgoCD** | App-of-apps; apps for Istio, observability, banking-apps, Flagger, DevSecOps |
| **ADO + GitHub** | Build/scan/release pipelines; Git as source of truth |
| **Canary + rollback** | Flagger with Istio; success rate & latency gates; auto rollback on failure |
| **mTLS** | Istio PeerAuthentication (STRICT in prod), DestinationRule ISTIO_MUTUAL |
| **Observability** | Prometheus, Grafana, Tempo (metrics, dashboards, tracing) |
| **DevSecOps** | Trivy in pipeline; Gatekeeper (no :latest, required labels); Key Vault + CSI/ESO |

## Customization

- Replace `YOUR_ORG` and `YOUR_ACR` in `deploy/argocd` and `deploy/overlays` with your GitHub org and ACR login server.
- Adjust canary steps and thresholds in `deploy/overlays/prod/canary-*.yaml`.
- Add staging environment by duplicating overlay and adding ArgoCD app.
