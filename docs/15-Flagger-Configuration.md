# Flagger Configuration
## Canary Resources, Metrics, and Webhooks

**Version:** 2.0

---

## 1. Flagger Installation (Helm)

```bash
helm repo add flagger https://flagger.app
helm install flagger flagger/flagger \
  --namespace istio-system \
  --set meshProvider=istio \
  --set metricsServer=http://prometheus.observability.svc.cluster.local:9090 \
  --set logLevel=info
```

- **meshProvider**: `istio` (other options: linkerd, appmesh, etc.).
- **metricsServer**: Prometheus URL used for canary analysis (request-success-rate, request-duration).
- **Namespace**: Same as Istio control plane (istio-system) or dedicated `flagger` namespace; ensure Flagger can create/update VirtualServices and DestinationRules in app namespaces (e.g. banking).

---

## 2. Canary Resource (Full Example)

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
    portDiscovery: true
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
      - name: smoke-test
        url: http://flagger-loadtester.banking/
        timeout: 5s
        metadata:
          type: bash
          cmd: "curl -s -o /dev/null -w '%{http_code}' http://accounts-service-canary.banking/health | grep -E '^200$'"
    alerts:
      - name: Slack or Teams (optional)
        severity: error
        providerRef:
          name: slack
          namespace: istio-system
  progressDeadlineSeconds: 600
```

- **targetRef**: The primary Deployment that Flagger will canary (Flagger creates a canary Deployment copy and manages traffic split).
- **analysis.threshold**: Number of failed checks before rollback (e.g. 5).
- **analysis.stepWeight**: Traffic % increase per step (e.g. 10 → 10%, 20%, 30%, 40%, 50% then full promotion).
- **analysis.metrics**: Prometheus queries; Flagger uses built-in queries for `request-success-rate` and `request-duration` when provider is Istio.
- **webhooks**: Optional; call a loadtester or custom service that runs curl/smoke test against canary; failure counts toward threshold.

---

## 3. Prometheus Metrics (Istio)

- Flagger expects Prometheus to have **Istio metrics** (e.g. `istio_requests_total`, `istio_request_duration_milliseconds`) for the canary and primary workloads. Ensure Prometheus scrapes Istio sidecars and that the metrics use the correct labels (e.g. `destination_workload`, `destination_canonical_service`).
- **request-success-rate**: Derived from success vs total requests.
- **request-duration**: p99 latency. Thresholds are configurable (e.g. max 500 ms).

---

## 4. Multiple Canaries (Chart Template)

- In Helm chart, range over a list of services and create one Canary per service:

```yaml
{{- range .Values.canary.services }}
---
apiVersion: flagger.app/v1beta1
kind: Canary
metadata:
  name: {{ .name }}
  namespace: {{ $.Release.Namespace }}
spec:
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: {{ .name }}
  service:
    port: {{ .port }}
    targetPort: {{ .targetPort }}
  analysis:
    interval: 1m
    threshold: 5
    maxWeight: 50
    stepWeight: 10
    metrics:
      - name: request-success-rate
        thresholdRange: { min: 99 }
        interval: 1m
      - name: request-duration
        thresholdRange: { max: 500 }
        interval: 1m
  progressDeadlineSeconds: 600
{{- end }}
```

- **values-prod.yaml**: `canary.services: [{ name: accounts-service, port: 80, targetPort: 8080 }, { name: api-gateway, port: 80, targetPort: 8080 }]`.

---

## 5. Rollback and Notifications

- **Rollback**: Automatic on threshold failures; no manual step. Flagger sets canary weight to 0 and scales down canary Deployment.
- **Notifications**: Configure Flagger alerting (Slack, Teams, etc.) so that on canary failed or rollback, a message is sent. Provider configured in Flagger namespace (Secret with webhook URL).

---

## 6. Summary

- **Install**: Flagger Helm in istio-system; set meshProvider=istio and metricsServer=Prometheus URL.
- **Canary CR**: One per Deployment; define targetRef, service port, analysis (interval, threshold, metrics, optional webhooks).
- **Quality gates**: request-success-rate ≥ 99%, request-duration p99 &lt; 500 ms; optional smoke webhook.
- **Deployment**: Canary CRs in Git (Helm chart or raw YAML); ArgoCD syncs with application; Flagger runs canary on next deployment.
