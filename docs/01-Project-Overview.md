# Project Overview
## Modern Digital Banking Platform on Microsoft Azure

**Version:** 2.0  
**Date:** March 2025  
**Roles:** Enterprise Cloud Architect, DevSecOps Engineer, Kubernetes Platform Engineer

---

## 1. Purpose and Scope

This project defines a **modern digital banking platform** on **Microsoft Azure** using **enterprise best practices**. The platform is designed for:

- **Multi-subscription landing zone** aligned with Azure Cloud Adoption Framework (CAF)
- **Zero Trust** security and **Well-Architected** resilience
- **Hub-and-Spoke** networking with Azure Firewall, private endpoints, and private DNS
- **Microservices** on **private AKS** with Istio service mesh
- **DevSecOps** and **GitOps** with **zero-touch** production deployments
- **Progressive delivery** (Flagger canary) with automated rollback
- **Multi-region disaster recovery** for AKS and data tier

---

## 2. Guiding Frameworks

| Framework | Application |
|-----------|-------------|
| **Azure Cloud Adoption Framework (CAF)** | Landing zone design, subscription governance, resource organization, identity and access |
| **Azure Well-Architected Framework (WAF)** | Reliability, security, cost optimization, operational excellence, performance efficiency |
| **Zero Trust** | Assume breach; verify explicitly; least-privilege; micro-segmentation; encryption (mTLS, TLS); continuous monitoring |
| **Hub and Spoke** | Central hub for shared services (Firewall, DNS, Bastion); spokes for workloads (AKS, data, APIM) |
| **DevSecOps / GitOps** | Security in pipeline (SAST, DAST, container/dependency scanning, secrets detection); Git as source of truth; ArgoCD reconciliation |
| **Zero-touch deployment** | No manual approval gates; canary quality gates (Flagger) drive promotion or rollback |

---

## 3. High-Level Capabilities

### 3.1 Infrastructure

- **Multi-subscription landing zone**: Management, connectivity (hub), and workload (spoke) subscriptions
- **Networking**: Hub VNet (Azure Firewall, Bastion, private DNS), spoke VNets (AKS, data, APIM, App Gateway)
- **Private connectivity**: Private endpoints for Azure SQL, Redis, Storage, Key Vault, ACR; private DNS zones
- **Compute**: Private AKS (no public API, private node pools)
- **Data**: Azure SQL Database, Azure Cache for Redis, Storage accounts (with private endpoints)
- **API & traffic**: API Management (internal VNet), Application Gateway with WAF, Azure Front Door

### 3.2 Application Platform

- **Packaging**: Helm charts and Helm templates for all AKS workloads
- **Namespace strategy**: Platform (istio-system, observability, argocd), application (banking, shared)
- **Autoscaling**: HPA/VPA and cluster autoscaler
- **Secrets**: CSI Secret Store / External Secrets with Azure Key Vault
- **Ingress**: Istio ingress gateway (north-south); optional Application Gateway as front

### 3.3 Service Mesh (Istio)

- **Traffic management**: VirtualServices, DestinationRules, canary routing
- **Security**: mTLS (STRICT in prod), authorization policies
- **Observability**: Metrics, access logs, distributed tracing

### 3.4 Progressive Delivery (Flagger)

- **Canary**: Staged traffic shift (e.g. 5% → 25% → 50% → 100%)
- **Quality gates**: Request success rate, latency (p99), custom metrics
- **Automated rollback**: On analysis failure; zero-touch

### 3.5 GitOps (ArgoCD)

- **Source of truth**: Git repository (GitHub)
- **Reconciliation**: ArgoCD syncs Helm/Kustomize from Git to AKS
- **App of Apps**: Bootstrap platform and application layers

### 3.6 DevSecOps Pipeline

- **CI/CD**: Build, test, container build, push to ACR; deploy via Git (ArgoCD)
- **Security**: SAST, DAST, container scanning (Trivy), dependency scanning, secrets detection (e.g. Gitleaks), policy (OPA/Gatekeeper)
- **Zero-touch**: Production deployment triggered by Git commit; Flagger runs canary

### 3.7 Monitoring and Observability

- **Metrics**: Prometheus, Azure Monitor; SLOs and alerting
- **Logs**: Azure Monitor Logs (Container Insights), optional Loki
- **Tracing**: Jaeger/Tempo; Istio integration

### 3.8 Disaster Recovery

- **Multi-region**: Primary + secondary region; AKS cluster per region; database replication (SQL geo-replication, Redis geo-replication); Front Door for failover

---

## 4. Document Map

| # | Document | Description |
|---|----------|-------------|
| 1 | **Project Overview** (this doc) | Purpose, scope, frameworks, capabilities |
| 2 | **High-Level Architecture (HLD)** | Component diagram, flows, CAF/WAF alignment |
| 3 | **Low-Level Architecture (LLD)** | Naming, resource specs, technical choices |
| 4 | **Networking Architecture** | VNets, subnets, peering, private endpoints, DNS |
| 5 | **Security Architecture** | Zero Trust, identity, network, data, DevSecOps controls |
| 6 | **DevSecOps Architecture** | Pipelines, security tools, policy |
| 7 | **GitOps Workflow** | ArgoCD, repo layout, sync strategy |
| 8 | **Progressive Delivery Architecture** | Flagger canary, quality gates, rollback |
| 9 | **Monitoring and Observability** | Metrics, logs, tracing, SLOs |
| 10 | **Disaster Recovery Architecture** | Multi-region, RTO/RPO, runbooks |
| 11 | **Cost Optimization** | Recommendations and controls |
| 12 | **Terraform Project Structure** | Modules, environments, state |
| 13 | **Helm Charts and Templates** | Chart layout, values, AKS deployment |
| 14 | **ArgoCD Configuration** | Applications, projects, RBAC |
| 15 | **Flagger Configuration** | Canary CRs, metrics, webhooks |

---

## 5. Target Audience

- **Enterprise Cloud Architects**: CAF/WAF, landing zone, DR
- **DevSecOps Engineers**: Pipelines, security controls, GitOps
- **Kubernetes Platform Engineers**: AKS, Istio, Helm, ArgoCD, Flagger

---

## 6. Out of Scope (Summary)

- Detailed application business logic
- Regulatory compliance runbooks (referenced only)
- Specific PII handling procedures (design only)
