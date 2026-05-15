# Deploy – GitOps targets

## Primary: Helm chart

**Banking application workloads are deployed using the Helm chart.**

- **Chart path**: `charts/banking-platform/`
- **ArgoCD**: `argocd/apps/banking-apps.yaml` defines Applications that use `path: charts/banking-platform` with Helm:
  - **banking-apps-nonprod**: `valueFiles: [values.yaml]`
  - **banking-apps-prod**: `valueFiles: [values.yaml, values-prod.yaml]` (mTLS STRICT, canary enabled)

The Helm chart includes:

- **Templates**: Namespace, Deployments, Services, HPAs for accounts-service, transactions-service, api-gateway
- **Istio**: Gateway, VirtualService, PeerAuthentication, DestinationRules (when mTLS is STRICT)
- **Flagger**: Canary resources for accounts-service and api-gateway (when `canary.enabled` in values-prod)

## Optional: Flux (alternative to Argo CD)

To use **Flux** instead of Argo CD as the GitOps engine, see **deploy/flux/** and [docs/17-GitOps-Flux.md](../docs/17-GitOps-Flux.md). Bootstrap with `flux bootstrap github` pointing at `deploy/flux/clusters/prod`. The same Helm chart and pipelines apply; only the sync engine changes.

## Optional: Kustomize (deploy/base and overlays)

The `base/` and `overlays/` layout is kept for teams that prefer Kustomize or raw YAML. For consistency with the architecture docs, **prefer the Helm chart** as the source of truth.
