# Flux GitOps (alternative to Argo CD)

Use this when you want **Flux** instead of Argo CD as the GitOps engine. The rest of the platform (pipelines, Flagger, Istio/Linkerd) is unchanged.

## Bootstrap Flux (one-time)

From a machine with `kubectl` and [Flux CLI](https://fluxcd.io/flux/installation/) installed, and Git write access to the repo:

```bash
flux bootstrap github \
  --owner=YOUR_ORG \
  --repository=banking-platform \
  --branch=main \
  --path=deploy/flux/clusters/prod \
  --personal
```

This creates a **GitRepository** and **Kustomization** in the cluster that point at `deploy/flux/clusters/prod`. Flux will then apply everything under that path (including the Kustomization that deploys the banking Helm chart and dependencies).

If the repo is already managed by Flux (e.g. after first bootstrap), use **install** instead of bootstrap:

```bash
flux install
# Then apply the GitRepository and Kustomizations from deploy/flux/
kubectl apply -k deploy/flux/
```

## Layout

- **clusters/prod/** – Kustomization that deploys this cluster (references source, then banking-app, etc.).
- **sources/** – GitRepository (and optional HelmRepository) definitions.
- **banking-platform/** – HelmRelease for the banking Helm chart (same as Argo CD’s banking-apps-prod).
- **flagger/** – HelmRelease or Kustomization for Flagger (install with meshProvider=istio or linkerd).

After bootstrap, Flux reconciles Git → cluster; your pipeline only needs to push image tag changes to Git (same as with Argo CD).

## Docs

See [docs/17-GitOps-Flux.md](../../docs/17-GitOps-Flux.md) for what Flux is and how it maps to this project.
