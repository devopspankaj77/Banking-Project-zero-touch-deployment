# GitOps Workflow
## ArgoCD, Repository Layout, and Sync Strategy

**Version:** 2.0

---

## 1. Principles

- **Git as source of truth**: Desired state (Helm values, Kustomize, raw manifests) lives in Git. No manual `kubectl apply` for steady state.
- **Declarative**: All manifests are declarative; ArgoCD reconciles cluster state with Git.
- **Automated sync**: ArgoCD periodically (or webhook-triggered) compares cluster to Git and applies drift correction (within sync policy).

---

## 2. Repository Layout (Recommended)

```
repo (e.g. banking-platform-deploy or monorepo)
├── charts/                          # Helm charts
│   ├── banking-platform/            # Umbrella or app chart
│   │   ├── Chart.yaml
│   │   ├── values.yaml
│   │   ├── values-nonprod.yaml
│   │   ├── values-prod.yaml
│   │   └── templates/
│   ├── istio/
│   └── observability/
├── argocd/                          # ArgoCD Application definitions
│   ├── app-of-apps.yaml             # Root application
│   ├── projects/
│   │   └── banking-platform.yaml
│   └── applications/
│       ├── istio.yaml
│       ├── observability.yaml
│       ├── banking-apps-nonprod.yaml
│       ├── banking-apps-prod.yaml
│       └── devsecops.yaml
├── base/                            # Optional Kustomize base
├── overlays/
│   ├── nonprod/
│   └── prod/
└── flagger/                         # Flagger Canary CRs (or inside chart)
    └── canary-*.yaml
```

- **Application code** can live in a separate repo; **pipeline** builds images, pushes to ACR, then updates **this** repo (image tag in `values-prod.yaml` or overlay).

---

## 3. ArgoCD Application Set or Single Apps

- **Option A**: One ArgoCD **Application** per workload (e.g. `banking-apps-prod`, `istio`, `observability`). App-of-apps points to `argocd/applications/` directory so all Application manifests are synced.
- **Option B**: **ApplicationSet** (Git generator) to create Applications per directory or per Helm values file (e.g. one app per environment from `charts/banking-platform/values-*.yaml`).

---

## 4. Sync Policy

| Application | Auto-sync | Prune | Self-heal | Notes |
|-------------|-----------|-------|------------|-------|
| istio, observability | Yes | Yes | Yes | Platform; safe to auto-sync |
| banking-apps-nonprod | Yes | Yes | Yes | Non-prod |
| banking-apps-prod | Optional (Yes for zero-touch) | Yes | Yes | Can use sync window or manual for extra safety |
| devsecops (Gatekeeper) | Yes | Yes | Yes | Policy |

- **Sync options**: CreateNamespace=true; PruneLast=true; ServerSideApply if needed.
- **Sync waves**: Use annotations (e.g. `argocd.argoproj.io/sync-wave: "0"`) so Istio CRDs and Flagger install before app canaries.

---

## 5. Flow: Code to Production

1. **Developer** pushes code to **GitHub** (app repo).
2. **Azure DevOps** pipeline: build → test → scan → build image → push to **ACR** with tag `$(Build.BuildId)` or semantic version.
3. Pipeline (or ArgoCD Image Updater) **updates deploy repo**: e.g. `charts/banking-platform/values-prod.yaml` → set `image.tag: <new-tag>`.
4. Pipeline commits and pushes to **main** (or **release/prod** branch).
5. **ArgoCD** (watching deploy repo) sees change; **syncs** prod application (Helm upgrade with new values).
6. **Flagger** detects new deployment; starts **canary** (e.g. 5% → 25% → 50% → 100%).
7. **Prometheus** metrics (success rate, latency) drive Flagger analysis; **pass** → promote; **fail** → **rollback**.

---

## 6. RBAC and Projects (ArgoCD)

- **Projects**: e.g. `default`, `banking-platform`. Limit which repos and namespaces each project can deploy to.
- **RBAC**: Read-only for developers; admin for platform team; use SSO (e.g. Azure AD) for ArgoCD UI/CLI.
- **Credentials**: Use HTTPS with token or SSH key for private repo; store in ArgoCD or use Azure DevOps artifact for read-only access.

---

## 7. Notifications (Optional)

- ArgoCD Notifications: Slack/Teams on sync success/failure, or when Flagger promotes/rolls back.
- Integrate with incident management (e.g. PagerDuty) for critical sync failures.
