# Helm Charts and Templates
## Application Packaging for AKS

**Version:** 2.0

---

## 1. Chart Layout

```
charts/
├── banking-platform/           # Umbrella or single app chart
│   ├── Chart.yaml
│   ├── values.yaml             # Default values
│   ├── values-nonprod.yaml
│   ├── values-prod.yaml
│   └── templates/
│       ├── _helpers.tpl
│       ├── namespace.yaml
│       ├── accounts-service/
│       │   ├── deployment.yaml
│       │   ├── service.yaml
│       │   ├── hpa.yaml
│       │   └── servicemonitor.yaml (optional)
│       ├── transactions-service/
│       │   ├── deployment.yaml
│       │   ├── service.yaml
│       │   └── hpa.yaml
│       ├── api-gateway/
│       │   ├── deployment.yaml
│       │   ├── service.yaml
│       │   └── hpa.yaml
│       ├── istio/
│       │   ├── gateway.yaml
│       │   ├── virtualservice.yaml
│       │   ├── destinationrule.yaml
│       │   └── peerauthentication.yaml
│       └── canary/              # Flagger Canary CRs (prod only)
│           └── canary-*.yaml
├── istio/                      # Optional: Istio control plane via Helm
│   └── (reference Istio Helm repo)
└── observability/
    ├── Chart.yaml
    ├── values.yaml
    └── templates/
        ├── prometheus/
        ├── grafana/
        └── tempo.yaml
```

---

## 2. Chart.yaml (Banking Platform)

```yaml
apiVersion: v2
name: banking-platform
description: Modern digital banking microservices
version: 1.0.0
appVersion: "1.0.0"
keywords:
  - banking
  - microservices
maintainers:
  - name: Platform Team
```

---

## 3. Values Structure

- **values.yaml**: Defaults (replicas, image pull policy, resource limits).
- **values-nonprod.yaml**: Override image tag, replicas (e.g. 1), disable canary, mTLS PERMISSIVE.
- **values-prod.yaml**: Override image tag (or leave for pipeline), replicas ≥ 2, enable canary, mTLS STRICT, HPA min/max.

Key values:

```yaml
# values.yaml (excerpt)
global:
  imageRegistry: acrbankingprod.azurecr.io
  namespace: banking

accountsService:
  image:
    repository: accounts-service
    tag: latest
  replicas: 2
  resources:
    requests: { memory: "64Mi", cpu: "50m" }
    limits:   { memory: "256Mi", cpu: "500m" }
  autoscaling:
    enabled: true
    minReplicas: 2
    maxReplicas: 10
    targetCPUUtilizationPercentage: 70

istio:
  mtls: STRICT   # or PERMISSIVE for nonprod
  gateway:
    hosts: ["api.banking.example.com"]

canary:
  enabled: true  # prod only
  accountsService: true
  apiGateway: true
```

---

## 4. Template Patterns

- **Deployment**: Use `{{ .Values.accountsService.image }}`, `{{ .Values.accountsService.replicas }}`; inject labels for Istio and Flagger; add volume mount for CSI Secret Store if using Key Vault.
- **Service**: ClusterIP; port 80 → targetPort 8080; selector from Deployment labels.
- **HPA**: `minReplicas`, `maxReplicas`, `targetCPUUtilizationPercentage` from values; scaleTargetRef = Deployment.
- **Istio**: Gateway (host, port); VirtualService (host, gateway, route to Service); DestinationRule (ISTIO_MUTUAL); PeerAuthentication (mtls mode from values).
- **Canary**: Flagger Canary CR; conditionally included with `{{- if .Values.canary.enabled }}` and `{{- if .Values.canary.accountsService }}`.

---

## 5. Namespace Strategy

- **banking**: All app workloads (accounts, transactions, api-gateway); Istio injection enabled via label `istio-injection: enabled`.
- **istio-system**: Istio control plane and ingress (deployed separately or via subchart).
- **observability**: Prometheus, Grafana, Tempo (separate chart or same repo).

---

## 6. Secrets Integration (Key Vault)

- **CSI Secret Store**: Pod spec includes volume from `csi.secrets-store` with `secretProviderClass` referencing Key Vault; env or file mount from that volume.
- **External Secrets Operator**: Sync from Key Vault to K8s Secret; Helm template references existing Secret name (created by ESO) or creates placeholder.
- **Values**: `keyVaultName`, `tenantId` (or use workload identity); no secrets in values files.

---

## 7. Ingress (Istio)

- **Istio Gateway**: TLS termination; host = custom domain; certificate from Key Vault or cert-manager.
- **VirtualService**: Route `/api/*` to api-gateway service; timeouts and retries in VirtualService.
- **Application Gateway**: In front of Istio (optional); backend pool = Istio ingress gateway LoadBalancer IP or internal; WAF policy attached to App Gateway.

---

## 8. ArgoCD Usage

- ArgoCD **Application** points to this chart: `path: charts/banking-platform`, `helm.valueFiles`: `values-prod.yaml`; **image tag** can be overridden via ArgoCD parameters or Image Updater so pipeline only updates Git (values-prod) with new tag.
