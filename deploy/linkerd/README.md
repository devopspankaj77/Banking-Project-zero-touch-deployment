# Linkerd Service Mesh

Alternative to Istio. Use when `mesh.provider: linkerd` in the banking-platform Helm values.

## Install (manual)

```bash
# 1. CRDs
linkerd install --crds | kubectl apply -f -

# 2. Control plane (generate certs first for production: https://linkerd.io/2.14/tasks/generate-certificates/)
linkerd install | kubectl apply -f -

# 3. Viz (Prometheus + Grafana for Linkerd metrics – required for Flagger)
linkerd viz install | kubectl apply -f -

# 4. SMI extension (TrafficSplit – required for Flagger canary on Linkerd 2.12+)
curl -sL https://linkerd.github.io/linkerd-smi/install | sh
linkerd smi install | kubectl apply -f -
```

## Install via Helm (e.g. in ArgoCD)

- **linkerd-crds**: `helm install linkerd-crds linkerd/linkerd-crds -n linkerd --create-namespace`
- **linkerd-control-plane**: Requires trust anchors and issuer certs (see Linkerd docs). Then:
  `helm install linkerd-control-plane linkerd/linkerd-control-plane -n linkerd --set-file identityTrustAnchorsPEM=ca.crt --set-file identity.issuer.tls.crtPEM=issuer.crt --set-file identity.issuer.tls.keyPEM=issuer.key`
- **linkerd-viz**: `helm install linkerd-viz linkerd/linkerd-viz -n linkerd-viz --create-namespace`

## Flagger for Linkerd

Install Flagger with Linkerd provider and Linkerd Viz Prometheus:

```bash
helm repo add flagger https://flagger.app
helm install flagger flagger/flagger -n flagger-system --create-namespace \
  --set meshProvider=linkerd \
  --set metricsServer=http://prometheus.linkerd-viz.svc.cluster.local:9090
```

## App namespace

Ensure the banking namespace has Linkerd injection:

```yaml
metadata:
  annotations:
    linkerd.io/inject: enabled
```

The Helm chart sets this when `mesh.provider: linkerd`.

## Ingress (north-south)

Use NGINX Ingress (or another) with the header required by Linkerd:

```yaml
nginx.ingress.kubernetes.io/configuration-snippet: |
  proxy_set_header l5d-dst-override $service_name.$namespace.svc.cluster.local:80;
  proxy_hide_header l5d-remote-ip;
  proxy_hide_header l5d-server-id;
```

Replace `$service_name` and `$namespace` with your api-gateway service and namespace.
