# Low-Level Design (LLD)
## Modern Banking Platform on AKS – Technical Specifications

**Version:** 1.0  
**Date:** March 2025  
**Depends on:** HLD.md

---

## 1. Scope

This LLD defines concrete technical choices, resource naming, configurations, and implementation details for the banking platform described in the HLD.

---

## 2. Naming Conventions

| Resource Type | Pattern | Example |
|---------------|---------|---------|
| Subscription / RG | `rg-<env>-<project>-<region>` | `rg-hub-bankingplatform-eus`, `rg-spoke-prod-bankingplatform-eus` |
| AKS Cluster | `aks-<env>-<project>-<region>` | `aks-prod-bankingplatform-eus` |
| VNet | `vnet-<env>-<project>-<region>` | `vnet-hub-bankingplatform-eus` |
| Key Vault | `kv-<project>-<env>-<unique>` | `kv-bankingplatform-prod-abc123` |
| ACR | `acr<project><env><unique>` | `acrbankingplatformprodxyz` |

---

## 3. Network Design (Hub & Spoke)

### 3.1 Address Space

| VNet | CIDR | Purpose |
|------|------|---------|
| Hub | 10.0.0.0/16 | Shared services, firewall, Bastion |
| Spoke Non-Prod | 10.1.0.0/16 | Dev/QA AKS |
| Spoke Staging | 10.2.0.0/16 | Staging AKS |
| Spoke Production | 10.3.0.0/16 | Production AKS |

### 3.2 Subnets (per spoke)

- `snet-aks-system` (e.g. 10.x.0.0/20): AKS system node pool
- `snet-aks-user` (e.g. 10.x.16.0/20): AKS user node pool
- `snet-aks-pod` (optional / separate): Pod CIDR if using Azure CNI with custom range

### 3.3 Connectivity

- Hub ↔ Spoke: VNet peering (or Azure Virtual WAN).
- No direct spoke-to-spoke; all egress/inspection via hub if required.
- Private AKS (private API, private nodes) for production.

---

## 4. AKS Configuration

### 4.1 Cluster Parameters

- **Kubernetes version**: 1.28+ (support policy).
- **Network**: Azure CNI or Azure CNI Overlay; Calico for network policy.
- **Identity**: Azure AD / Entra ID integration; workload identity where applicable.
- **Node pools**: System pool (min 2); User pool(s) for workloads (autoscaling).

### 4.2 Add-ons (via Terraform/ArgoCD)

- **Azure Monitor** (container insights) for metrics/logs to Log Analytics.
- **Azure Policy** add-on for policy enforcement (optional).
- **OIDC** for federated identity with GitHub/ADO.

---

## 5. Git & CI/CD

### 5.1 Repository Layout (GitHub)

```
banking-platform/
├── .github/                    # GitHub Actions (optional hooks)
├── apps/                       # Application source
│   ├── accounts-service/
│   ├── transactions-service/
│   └── api-gateway/
├── infra/                      # Terraform/Bicep
│   ├── hub/
│   ├── spoke-nonprod/
│   ├── spoke-staging/
│   └── spoke-prod/
├── deploy/                     # GitOps targets
│   ├── base/                   # Kustomize base
│   ├── overlays/
│   │   ├── nonprod/
│   │   ├── staging/
│   │   └── prod/
│   ├── argocd/                 # ArgoCD Application definitions
│   │   ├── app-of-apps.yaml
│   │   ├── istio.yaml
│   │   ├── observability.yaml
│   │   └── apps/
│   └── canary/                 # Flagger Canary CRs
├── pipelines/                  # Azure DevOps YAML
│   ├── build-and-scan.yml
│   ├── deploy-nonprod.yml
│   └── release-prod.yml
└── devsecops/                  # Policy, OPA, Gatekeeper
```

### 5.2 Azure DevOps Pipelines

| Pipeline | Trigger | Steps |
|----------|---------|--------|
| **build-and-scan** | PR / push to main | Build, unit test, SAST (SonarQube), container build, Trivy scan, push to ACR |
| **deploy-nonprod** | Merge to main | Deploy to non-prod via ArgoCD (image tag update in deploy/overlays/nonprod) |
| **release-prod** | Tag or manual | Update deploy/overlays/prod (image tag); ArgoCD syncs; Flagger runs canary |

- **Service connection**: Azure RM + ACR; optional GitHub connection for source.
- **Variable groups**: Per environment (ACR name, cluster name, ArgoCD API if needed).

---

## 6. ArgoCD Design

### 6.1 Installation

- ArgoCD installed in **hub** cluster (or dedicated management cluster) in namespace `argocd`.
- Or: ArgoCD per spoke with same Application manifests (different target cluster).

### 6.2 App of Apps

- **Application** `app-of-apps` points to `deploy/argocd/apps` (directory of Applications).
- Child Applications:
  - **istio** – Istio control plane + gateways
  - **observability** – Prometheus, Grafana, Loki, Tempo/Jaeger
  - **banking-apps** – Kustomize overlay for the banking services (per env)
  - **flagger** – Flagger controller + Canary definitions
  - **devsecops** – Gatekeeper constraints, OPA (if used)

### 6.3 Sync Policy

- **Auto-sync** enabled for non-prod; **manual sync** or **automated with approval** for prod (optional).
- Sync waves: 0 = Istio/CRDs; 1 = Flagger; 2 = Apps; 3 = Canaries.

---

## 7. Istio & mTLS

### 7.1 Istio Version & Mode

- **Istio**: 1.20+; installed via Istio operator or Helm in `istio-system` namespace.
- **Profile**: `default` or `production` (minimal sidecar, strict resource limits).

### 7.2 mTLS

- **PeerAuthentication** (namespace or mesh-wide): `STRICT` in production.
- **DestinationRule**: `ISTIO_MUTUAL` for relevant services.
- Certificates: Istio CA (default) or **cert-manager** + custom CA; rotation as per Istio docs.

### 7.3 Gateways

- **Public**: `istio-ingressgateway` for north-south (TLS termination).
- **Internal**: Optional internal gateway for east-west with mTLS.

---

## 8. Flagger & Canary

### 8.1 Flagger Installation

- Flagger in `istio-system` (or `flagger` namespace); mesh provider: **Istio**.
- Metrics server: **Prometheus** (already in observability stack).

### 8.2 Canary Resource (Example)

- **Target**: Deployment (e.g. `accounts-service`).
- **Service**: Istio `VirtualService` + `DestinationRule`.
- **Steps**: 5% → 25% → 50% → 100% (configurable).
- **Analysis**:
  - **Interval**: 1m.
  - **Threshold**: 5 (failures allowed before rollback).
  - **Metrics**:
    - `request-success-rate` (min 99%)
    - `request-duration` (p99 < 500ms)
  - **Webhooks** (optional): Integration tests, smoke tests.

### 8.3 Rollback

- On analysis failure: Flagger rolls back canary (revert to primary); no manual step.
- Notifications: Slack/Teams via Flagger or ArgoCD notifications.

---

## 9. Observability Stack

### 9.1 Components

| Component | Namespace | Purpose |
|-----------|-----------|---------|
| Prometheus | observability | Metrics scrape (Istio, apps, node) |
| Grafana | observability | Dashboards, alerting UI |
| Loki | observability | Log aggregation |
| Tempo / Jaeger | observability | Distributed tracing (Istio integration) |
| Kube-state-metrics | observability | K8s object metrics |

### 9.2 Instrumentation

- **Istio**: Metrics and traces exported to Prometheus and Tempo/Jaeger.
- **Apps**: Prometheus client libraries; trace context propagation (W3C/Jaeger).
- **Logs**: Stdout/stderr → Loki (e.g. Promtail or Azure Monitor agent).

### 9.3 SLO & Alerts

- SLOs: Error rate, latency (e.g. 99.9% success, p99 < 500ms).
- Alerts: Prometheus Alertmanager → PagerDuty/Teams; critical alerts can be referenced in runbooks.

---

## 10. DevSecOps Specifications

### 10.1 Pipeline Security

- **SAST**: SonarQube (or Azure DevOps SAST) in `build-and-scan`; quality gate on new issues.
- **Container**: Trivy scan; fail on HIGH/CRITICAL CVEs; base image pinning.
- **Secrets**: TruffleHog or GitLeaks in pipeline; no commits of secrets.
- **SBOM**: Syft or Trivy SBOM generation; store in artifact repo or ADO.

### 10.2 Cluster Security

- **OPA Gatekeeper**: Policies – e.g. require labels, no `latest` tag, block privileged pods.
- **Pod Security**: PSA (Restricted) or Gatekeeper constraints.
- **Network**: Calico/NetworkPolicy – default deny, allow only required paths (e.g. to Istio, Prometheus).

### 10.3 Secrets Management

- **Azure Key Vault** – secrets (DB credentials, API keys).
- **CSI Secret Store** or **External Secrets Operator** – sync to K8s Secrets in namespaces.
- **Sealed Secrets** (optional) – encrypt secrets in Git for ArgoCD.

### 10.4 Image & Runtime

- **ACR**: Private; image signing (notation/cosign) optional.
- **Runtime**: Non-root containers; read-only filesystem where possible.

---

## 11. Quality Gates (Canary Success Criteria) – Summary

| Gate | Source | Threshold |
|------|--------|-----------|
| Request success rate | Prometheus (Istio metrics) | ≥ 99% |
| Request duration p99 | Prometheus | < 500ms (configurable) |
| 5xx rate | Prometheus | No increase vs baseline |
| Custom (optional) | Prometheus / webhook | Per business metric |

Flagger uses these in **CanaryAnalysis**; failure triggers automatic rollback.

---

## 12. Implementation Order

1. **Infra**: Hub VNet, Spoke VNets, peering; AKS (nonprod → staging → prod).
2. **Bootstrap**: ArgoCD, Istio, observability (Prometheus, Grafana, Loki, Tempo).
3. **DevSecOps**: ACR, pipeline (build-and-scan), Gatekeeper, secrets (Key Vault + CSI/ESO).
4. **Apps**: Deploy base app manifests; Istio VirtualService/DestinationRule; mTLS.
5. **Flagger**: Canary resources; test canary and rollback.
6. **Documentation**: Runbooks, ADO variable groups, ArgoCD sync procedures.

---

## 13. References

- HLD: `docs/HLD.md`
- [Flagger – Istio canary](https://docs.flagger.app/providers/istio)
- [Istio – mTLS](https://istio.io/latest/docs/tasks/security/authentication/authn-policy/)
- [ArgoCD – App of Apps](https://argo-cd.readthedocs.io/en/stable/operator-manual/cluster-bootstrapping/)
