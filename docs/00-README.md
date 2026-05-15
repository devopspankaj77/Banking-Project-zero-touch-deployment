# Banking Platform – Architecture Documentation

This folder contains the full enterprise architecture for the **Modern Digital Banking Platform** on Microsoft Azure.

## Document Index

| # | Document | Description |
|---|----------|-------------|
| **01** | [Project Overview](01-Project-Overview.md) | Purpose, scope, CAF/WAF/Zero Trust, capabilities |
| **02** | [High-Level Architecture (HLD)](02-High-Level-Architecture.md) | Component map, flows, multi-subscription |
| **03** | [Low-Level Architecture (LLD)](03-Low-Level-Architecture.md) | Naming, network, AKS, data, Helm, GitOps |
| **04** | [Networking Architecture](04-Networking-Architecture.md) | Hub-spoke, private endpoints, DNS, firewall |
| **05** | [Security Architecture](05-Security-Architecture.md) | Zero Trust, identity, network, data, DevSecOps |
| **06** | [DevSecOps Architecture](06-DevSecOps-Architecture.md) | CI/CD, zero-touch, SAST/DAST, scanning, policy |
| **07** | [GitOps Workflow](07-GitOps-Workflow.md) | ArgoCD, repo layout, sync strategy |
| **08** | [Progressive Delivery Architecture](08-Progressive-Delivery-Architecture.md) | Flagger canary, quality gates, rollback |
| **09** | [Monitoring and Observability](09-Monitoring-and-Observability.md) | Metrics, logs, tracing, SLO, alerting |
| **10** | [Disaster Recovery Architecture](10-Disaster-Recovery-Architecture.md) | Multi-region, AKS, SQL, Redis, runbooks |
| **11** | [Cost Optimization](11-Cost-Optimization.md) | Tagging, right-sizing, reservations |
| **12** | [Terraform Project Structure](12-Terraform-Project-Structure.md) | Modules, environments, dependency order |
| **13** | [Helm Charts and Templates](13-Helm-Charts-and-Templates.md) | Chart layout, values, Istio, canary |
| **14** | [ArgoCD Configuration](14-ArgoCD-Configuration.md) | Applications, projects, sync waves |
| **15** | [Flagger Configuration](15-Flagger-Configuration.md) | Canary CRs, metrics, webhooks |
| **16** | [Mesh Options](16-Mesh-Options.md) | Istio vs Linkerd, how to switch |
| **17** | [GitOps with Flux](17-GitOps-Flux.md) | What is Flux, Flux vs Argo CD, how to use in this project |
| **18** | [Enterprise Tools Gaps](18-Enterprise-Tools-Gaps.md) | Tools not used (or underused) and recommendations for enterprise |
| **19** | [Gap Closure Order](19-Gap-Closure-Order.md) | ESO, cert-manager, Gatekeeper, image signing, Velero – what was added and order |
| **20** | [Zero-Touch Deployment](20-Zero-Touch-Deployment.md) | End-to-end flow: pipeline → ArgoCD/Flux → Flagger → Istio/Linkerd, observability, Helm |

## Quick Links

- **Infrastructure (Terraform)**: `../infra/terraform/`
- **Helm charts**: `../charts/`
- **Deploy (ArgoCD/Kustomize)**: `../deploy/`
- **Pipelines**: `../pipelines/`
- **Applications**: `../apps/`
