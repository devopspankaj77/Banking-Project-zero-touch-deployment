# High-Level Design (HLD)
## Modern Banking Platform on AKS – Hub & Spoke Architecture

**Version:** 1.0  
**Date:** March 2025  
**Status:** Draft for Implementation

---

## 1. Executive Summary

This document describes the high-level design for a **modern banking platform** deployed on **Azure Kubernetes Service (AKS)** using a **Hub & Spoke** topology. The platform provides **zero-touch deployment** to production via **canary releases**, **GitOps (ArgoCD)**, **CI/CD (Azure DevOps)**, **mTLS**, **observability**, and a full **DevSecOps** posture.

---

## 2. Design Principles

| Principle | Description |
|-----------|-------------|
| **Zero-touch deployment** | Production deployments are automated; canary progression and rollback are driven by quality gates (Flagger + Istio). |
| **GitOps** | Desired state lives in Git; ArgoCD reconciles cluster state. |
| **Security by default** | mTLS between services, secret management, image scanning, policy-as-code. |
| **Observability** | Metrics, logs, and traces collected and correlated for SRE and incident response. |
| **Hub & Spoke** | Central hub for shared services (ArgoCD, observability, policy); spokes for workloads (dev/staging/prod). |

---

## 3. Architecture Overview

### 3.1 Hub & Spoke Model

```
                    ┌─────────────────────────────────────────────────────────┐
                    │                    HUB (Management)                       │
                    │  ┌─────────┐ ┌──────────┐ ┌────────────┐ ┌─────────────┐  │
                    │  │ ArgoCD  │ │ Grafana  │ │ Prometheus │ │ Policy/OPA  │  │
                    │  │ (GitOps)│ │ Dashboards│ │  Metrics   │ │  Gatekeeper │  │
                    │  └────┬────┘ └────┬─────┘ └─────┬──────┘ └──────┬──────┘  │
                    └───────┼──────────┼─────────────┼────────────────┼─────────┘
                            │          │             │                │
         ┌──────────────────┼──────────┼─────────────┼────────────────┼──────────────────┐
         │                  ▼          ▼             ▼                ▼                  │
         │  ┌─────────────────────────────────────────────────────────────────────────┐  │
         │  │                    Azure Virtual WAN / Hub VNet                           │  │
         │  └─────────────────────────────────────────────────────────────────────────┘  │
         │                                    │                                           │
         │     ┌──────────────────────────────┼──────────────────────────────┐           │
         │     ▼                              ▼                              ▼           │
         │  ┌──────────────┐           ┌──────────────┐           ┌──────────────┐       │
         │  │   SPOKE 1    │           │   SPOKE 2    │           │   SPOKE 3    │       │
         │  │   (Non-Prod) │           │   (Staging)  │           │  (Production)│       │
         │  │   AKS        │           │   AKS        │           │   AKS        │       │
         │  │   - Apps     │           │   - Canary   │           │   - Canary   │       │
         │  │   - Istio    │           │   - Istio    │           │   - Flagger  │       │
         │  └──────────────┘           └──────────────┘           └──────────────┘       │
         └───────────────────────────────────────────────────────────────────────────────┘
```

- **Hub**: Shared management plane (optional separate AKS or shared services cluster), or shared services within a single hub AKS.
- **Spokes**: Per-environment AKS clusters (e.g., non-prod, staging, production) or namespaces, with VNet peering / connectivity to hub.

### 3.2 Component Map

| Layer | Components | Purpose |
|-------|------------|---------|
| **Source & CI/CD** | GitHub, Azure DevOps | Repos (GitHub), build/test/deploy (ADO pipelines) |
| **GitOps** | ArgoCD | Sync desired state from Git to AKS; application lifecycle |
| **Service Mesh** | Istio | mTLS, traffic management, canary routing |
| **Progressive Delivery** | Flagger | Canary/blue-green; automated promotion/rollback based on metrics and checks |
| **Observability** | Prometheus, Grafana, Loki, Tempo/Jaeger | Metrics, dashboards, logs, traces |
| **Security** | cert-manager, Vault/ASO, OPA/Gatekeeper, Trivy, SonarQube | mTLS certs, secrets, policy, scanning |
| **Platform** | AKS, Azure Net, Azure AD / Entra ID | Compute, network, identity |

---

## 4. Key Flows

### 4.1 Deployment Flow (Zero-Touch to Production)

1. **Developer** pushes code to **GitHub** (feature branch or main).
2. **Azure DevOps** pipeline triggers:
   - Build, unit tests, SAST/DAST, container build, push to ACR.
   - (Optional) Deploy to dev/spoke; run integration tests.
3. **Merge to main** (or release branch) updates **Git** (e.g., image tags in Kustomize/Helm values).
4. **ArgoCD** detects Git change and syncs **Staging** spoke first (or staging namespace).
5. **Flagger** on staging/prod runs **canary** for the new version:
   - Shifts a small % of traffic to canary.
   - Evaluates **quality criteria** (error rate, latency, custom metrics).
   - If criteria pass → promote to 100%; if fail → **auto rollback**.
6. No manual approval in the critical path; quality gates define “successful deployment.”

### 4.2 Security Flow (mTLS & Secrets)

- **Istio** provides mTLS between pods (strict mode in prod).
- **cert-manager** or **Istio’s built-in CA** issues workload certificates.
- Secrets: **Azure Key Vault** → **CSI Secret Store** or **External Secrets Operator** → Kubernetes Secrets (used by apps and Istio).

### 4.3 Observability Flow

- **Prometheus** scrapes metrics from Istio, apps, and node exporters.
- **Grafana** visualizes metrics and (optionally) logs/traces.
- **Loki** (or Azure Monitor) for logs; **Tempo** or **Jaeger** for traces (Istio integration).
- Alerts and SLOs can drive Flagger canary success/failure (e.g., error rate SLO).

---

## 5. Quality Gates for Canary (Success Criteria)

- **Error rate** below threshold (e.g., 0.1%).
- **Latency** (p95/p99) within SLO.
- **No increase in 5xx** beyond baseline.
- Optional: **custom metrics** (e.g., business KPIs), **prometheus checks**.
- **Flagger** uses these to decide: **promote** or **rollback** (zero-touch).

---

## 6. DevSecOps Posture

- **SAST**: SonarQube or Azure DevOps SAST in pipeline.
- **Container scanning**: Trivy (or equivalent) in ADO; block deployment on critical CVEs.
- **Secrets**: No secrets in Git; Key Vault + CSI/ESO.
- **Policy**: OPA/Gatekeeper for cluster policies (e.g., no latest tag, required labels).
- **mTLS**: Enforced in production via Istio.
- **RBAC**: Least privilege for ADO, ArgoCD, and AKS.

---

## 7. Out of Scope (HLD)

- Detailed LLD (see LLD.md).
- Exact resource naming and quotas.
- BCDR and compliance runbooks (referenced only).

---

## 8. References

- LLD: `docs/LLD.md`
- Azure Hub & Spoke: [Azure documentation](https://learn.microsoft.com/en-us/azure/architecture/reference-architectures/hybrid-networking/hub-spoke)
- ArgoCD: https://argo-cd.readthedocs.io/
- Flagger: https://docs.flagger.app/
- Istio: https://istio.io/
