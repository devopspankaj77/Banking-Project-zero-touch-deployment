# Helm charts

## banking-platform

Helm chart for the banking microservices (accounts-service, transactions-service, api-gateway) and **service mesh** (Istio or Linkerd) + Flagger canary.

- **Default mesh: Istio** – use `values.yaml` + `values-prod.yaml`. Renders Istio Gateway, VirtualService, PeerAuthentication, DestinationRules.
- **Alternative mesh: Linkerd** – use `values.yaml` + `values-linkerd.yaml`. Renders no Istio CRs; namespace gets `linkerd.io/inject: enabled`; Flagger uses MetricTemplates for Linkerd Viz. See [Mesh Options](../docs/16-Mesh-Options.md) and [deploy/linkerd/README.md](../deploy/linkerd/README.md).

### Structure

```
banking-platform/
├── Chart.yaml
├── values.yaml          # Defaults
├── values-prod.yaml     # Prod overrides (mTLS STRICT, canary)
├── templates/
│   ├── _helpers.tpl
│   ├── namespace.yaml
│   ├── accounts-service/deployment.yaml   # Deployment, Service, HPA
│   ├── transactions-service/deployment.yaml
│   ├── api-gateway/deployment.yaml
│   ├── istio/
│   │   ├── gateway.yaml
│   │   ├── peerauthentication.yaml
│   │   └── destinationrule.yaml
│   └── canary/
│       ├── canary-accounts.yaml
│       └── canary-api-gateway.yaml
```

### Install (local)

```bash
helm install banking ./banking-platform -f values.yaml -f values-prod.yaml -n banking --create-namespace
```

### ArgoCD

ArgoCD Applications in `deploy/argocd/apps/banking-apps.yaml` use this chart with `path: charts/banking-platform` and Helm `valueFiles` for nonprod and prod.

### Overriding image tags

- **CI/CD**: Pipeline updates `values-prod.yaml` (or a dedicated values file) with new `image.tag` and pushes to Git; ArgoCD syncs.
- **ArgoCD parameters**: In the Application spec, use `helm.parameters` to set e.g. `accountsService.image.tag`.
- **Image Updater**: Use ArgoCD Image Updater to set image tags from ACR.
