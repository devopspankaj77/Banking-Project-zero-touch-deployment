# Progressive Delivery Architecture
## Flagger Canary, Quality Gates, and Automated Rollback

**Version:** 2.0

---

## 1. Goals

- **Zero-touch production deployment**: New version is promoted only if **quality gates** pass; no manual approval in the critical path.
- **Canary**: Traffic is shifted gradually (e.g. 5% → 25% → 50% → 100%) to the new version while metrics are analyzed.
- **Automated rollback**: If analysis fails (e.g. error rate spike, latency breach), Flagger **rolls back** to the primary version without human intervention.

---

## 2. Components

| Component | Role |
|-----------|------|
| **Flagger** | Controller that watches Canary CRs; creates canary Deployment/Service; drives Istio VirtualService weight; runs analysis. |
| **Istio** | VirtualService splits traffic between primary and canary; DestinationRule for subsets. |
| **Prometheus** | Supplies metrics (request-success-rate, request-duration) to Flagger. |
| **Optional webhook** | HTTP or script webhook for custom checks (e.g. smoke test, contract test). |

---

## 3. Canary Resource (Example)

```yaml
apiVersion: flagger.app/v1beta1
kind: Canary
metadata:
  name: accounts-service
  namespace: banking
spec:
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: accounts-service
  service:
    port: 80
    targetPort: 8080
  analysis:
    interval: 1m
    threshold: 5
    maxWeight: 50
    stepWeight: 10
    metrics:
      - name: request-success-rate
        thresholdRange:
          min: 99
        interval: 1m
      - name: request-duration
        thresholdRange:
          max: 500
        interval: 1m
    webhooks:
      - name: smoke
        url: http://flagger-loadtester.banking/
        timeout: 5s
        metadata:
          type: bash
          cmd: "curl -s -o /dev/null -w '%{http_code}' http://accounts-service-canary.banking/health"
  progressDeadlineSeconds: 600
```

- **threshold: 5**: After 5 failed analysis checks, canary is rolled back.
- **stepWeight: 10**: Traffic to canary increases by 10% per successful interval (e.g. 10 → 20 → 30 → 40 → 50 then full promotion).
- **maxWeight: 50**: Canary receives at most 50% before full promotion (then 100% and primary scaled down).

---

## 4. Quality Gates (Metrics)

| Metric | Source | Typical threshold |
|--------|--------|--------------------|
| request-success-rate | Prometheus (Istio metrics) | ≥ 99% |
| request-duration (p99) | Prometheus | &lt; 500 ms (configurable) |
| Custom (e.g. 5xx rate) | Prometheus | No increase vs baseline |

- Flagger queries **Prometheus**; metrics must be available from the mesh (Istio sidecar). Prometheus URL is set in Flagger (e.g. `http://prometheus.observability:9090`).

---

## 5. Traffic Flow (Istio)

- **Primary** and **canary** each have a Deployment and Service. Flagger creates/updates **VirtualService** with **HTTPRoute** that splits traffic by weight (e.g. 90% primary, 10% canary).
- **DestinationRule** defines subsets `primary` and `canary`; VirtualService references these subsets and sets weight per route.

---

## 6. Rollback Behavior

- On **analysis failure**: Flagger sets canary weight to 0; scales down canary Deployment; restores primary as sole backend. No manual step.
- **Notifications**: Flagger can send events to Slack/Teams (e.g. via Notifications controller or custom webhook) on rollback.

---

## 7. Deployment Order (Sync Waves)

- **Wave 0**: Istio CRDs, Flagger CRDs, Istio control plane, Flagger controller.
- **Wave 1**: Prometheus, Grafana (for Flagger metrics).
- **Wave 2**: Application Deployments and Services (primary).
- **Wave 3**: Canary resources (Flagger watches Deployments; canary starts when new version is deployed).

---

## 8. Configuration Summary

- **Provider**: `meshProvider: istio` in Flagger Helm values.
- **Metrics server**: `metricsServer: http://prometheus.observability.svc:9090`.
- **Canary CRs**: Stored in Git (e.g. `deploy/overlays/prod/canary-*.yaml` or inside Helm chart) and deployed by ArgoCD with the application.
