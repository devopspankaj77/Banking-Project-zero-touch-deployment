# Service Mesh Options
## Istio vs Linkerd

The platform supports two service meshes. Choose one per environment.

| Feature | Istio | Linkerd |
|--------|--------|---------|
| **mTLS** | PeerAuthentication + DestinationRule | Automatic (identity on by default) |
| **Traffic split** | VirtualService (weight) | SMI TrafficSplit (Flagger creates it) |
| **Ingress** | Istio Gateway + VirtualService | NGINX/other Ingress + `l5d-dst-override` header |
| **Observability** | Prometheus + Istio metrics | Linkerd Viz (Prometheus + Grafana) |
| **Flagger** | meshProvider: istio | meshProvider: linkerd; MetricTemplates for Linkerd Viz |
| **Resource footprint** | Heavier (sidecar + control plane) | Lighter (rust proxy, smaller control plane) |
| **Complexity** | Higher (CRDs, policies) | Lower (minimal config) |

## How to use Istio (default)

- Set `mesh.provider: istio` (or leave unset) in Helm values.
- Deploy Istio control plane first (see `deploy/argocd/apps/istio.yaml`).
- Install Flagger with `meshProvider: istio`, `metricsServer: http://prometheus.observability:9090`.
- Banking chart renders: Gateway, VirtualService, PeerAuthentication, DestinationRules, Canary (built-in metrics).

## How to use Linkerd

- Set `mesh.provider: linkerd` and use `values-linkerd.yaml` (or merge into your values).
- Deploy Linkerd control plane and Linkerd Viz (see `deploy/linkerd/` and ArgoCD app `deploy/argocd/apps/linkerd.yaml`).
- Install Flagger with `meshProvider: linkerd`, `metricsServer: http://prometheus.linkerd-viz:9090`.
- Banking chart renders: no Istio CRs; namespace gets `linkerd.io/inject: enabled`; Canary uses MetricTemplates (Linkerd Viz Prometheus).
- For ingress, use NGINX (or other) with annotation `l5d-dst-override` to internal service (see Linkerd ingress docs).

## Switching mesh

- Use a separate ArgoCD Application (or value file) per mesh: e.g. `banking-apps-prod` with `values-prod.yaml` (Istio) vs `values-prod-linkerd.yaml` (Linkerd).
- Do not install both meshes in the same namespace; choose one.
