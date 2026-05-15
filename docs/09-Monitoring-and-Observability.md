# Monitoring and Observability
## Metrics, Logs, Tracing, and Alerting

**Version:** 2.0

---

## 1. Pillars

| Pillar | Components | Purpose |
|--------|------------|---------|
| **Metrics** | Prometheus, Azure Monitor (Container Insights), custom app metrics | SLOs, dashboards, alerting, Flagger canary analysis |
| **Logs** | Azure Monitor Logs (Log Analytics), Container Insights, optional Loki | Centralized logs, search, retention |
| **Tracing** | Jaeger, Tempo, or Application Insights; Istio integration | Distributed tracing, latency analysis |
| **Alerting** | Prometheus Alertmanager, Azure Monitor Alerts | Notify on SLO breach, errors, capacity |

---

## 2. Metrics Architecture

- **Prometheus**: Deployed in AKS (e.g. `observability` namespace); scrapes Istio sidecars, Pod/Service metrics, node exporter, and app metrics (e.g. /metrics endpoint).
- **Azure Monitor**: Container Insights enabled on AKS; metrics and logs flow to Log Analytics workspace; optional Prometheus scraping via Azure Monitor agent.
- **Flagger**: Uses Prometheus for canary analysis (request-success-rate, request-duration). Prometheus URL configured in Flagger (e.g. `http://prometheus.observability:9090`).
- **Grafana**: Dashboards for Prometheus and/or Azure Monitor; datasources = Prometheus + Log Analytics + Tempo/Jaeger.

---

## 3. Logging

- **Container logs**: stdout/stderr from AKS pods → Container Insights → Log Analytics; query with KQL.
- **Istio access logs**: Optional export to Log Analytics or Loki for request-level logs.
- **Azure PaaS**: Diagnostic settings for Key Vault, SQL, Storage, Firewall → Log Analytics or Storage.
- **Retention**: Per policy (e.g. 90 days hot, archive to Storage for compliance).

---

## 4. Distributed Tracing

- **Istio**: Trace context propagation (W3C or Jaeger); telemetry provider = Jaeger or Tempo.
- **Jaeger/Tempo**: Deployed in `observability`; ingest from Istio and application SDKs; Grafana can query Tempo for traces.
- **Application Insights**: Optional; use OpenTelemetry or SDK for app-level spans; correlate with Istio traces.

---

## 5. SLO and Alerting

- **SLOs**: e.g. 99.9% success rate for API; p99 latency &lt; 500 ms. Expose via Prometheus (e.g. recording rules or Sloth).
- **Alerts**: Prometheus Alertmanager (e.g. HighErrorRate, HighLatency, PodCrashLooping) and/or Azure Monitor alerts (e.g. AKS node health, SQL DTU).
- **Routing**: Critical → PagerDuty/Teams; warning → Slack/email. Use labels and routing in Alertmanager.

---

## 6. Dashboards

- **Grafana**: Kubernetes cluster overview, Istio mesh, application dashboards, Flagger canary status; reuse community dashboards (e.g. Istio, Kubernetes).
- **Azure**: Workbooks for AKS, SQL, Firewall; Log Analytics queries for ad-hoc analysis.

---

## 7. Deployment

- **Prometheus, Grafana, Tempo/Jaeger**: Deployed via Helm or ArgoCD from `deploy/observability` or `charts/observability`.
- **Azure Monitor**: Enabled in AKS via Terraform (oms_agent / monitoring block); Log Analytics workspace created by Terraform.
