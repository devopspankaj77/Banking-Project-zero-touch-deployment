# Zero-Touch Deployment – End-to-End Flow

This document describes how the banking platform achieves **zero-touch deployment** using **Pipelines**, **ArgoCD/Flux**, **Flagger**, **Istio/Linkerd**, **Observability**, and **Helm charts**.

---

## 1. What “Zero-Touch” Means Here

- **No manual deploy steps**: No one runs `kubectl apply` or clicks “Deploy” in the pipeline for the application.
- **Git as source of truth**: The pipeline updates Git (e.g. image tag in Helm values); **ArgoCD** (or Flux) syncs from Git to the cluster.
- **Progressive delivery**: In production, **Flagger** runs the canary and **automatically** promotes or rolls back based on metrics—no manual “promote” button.

**Optional “one touch”**: Some enterprises add a **manual approval** before updating the **production** image tag in Git. After that approval, the rest (ArgoCD sync, Flagger canary) is still zero-touch.

---

## 2. Tools and Their Roles

| Tool | Role in zero-touch |
|------|---------------------|
| **Pipeline (Azure DevOps)** | Build, test, security, container build/push; then **updates Git** (e.g. `values-nonprod.yaml` with new image tag) and pushes. No `kubectl` in pipeline. |
| **ArgoCD (or Flux)** | **GitOps**: Watches the Git repo; when the pipeline pushes a new image tag, ArgoCD **auto-syncs** (syncPolicy.automated) and applies the Helm release. |
| **Helm charts** | Define the application (Deployments, Services, Canary resources). ArgoCD deploys using `charts/banking-platform` and value files (e.g. `values.yaml`, `values-nonprod.yaml`). |
| **Flagger** | Watches the primary Deployment; when ArgoCD applies a new version (new image tag), Flagger runs the **canary** (traffic shift, metrics). **Automatically** promotes or rolls back—no manual step. |
| **Istio or Linkerd** | **Service mesh**: Provides traffic splitting (for canary) and metrics. Flagger uses these metrics (e.g. success rate, latency) to decide promote vs rollback. |
| **Observability (Prometheus, etc.)** | Supplies **metrics** (e.g. request success rate, latency) that Flagger queries. Without observability, Flagger cannot run the canary analysis. |

---

## 3. End-to-End Flow (NonProd – Fully Zero-Touch)

```
Developer merges to main
        │
        ▼
┌─────────────────────────────────────────────────────────────────┐
│  PIPELINE (Azure DevOps)                                         │
│  • Build & unit test                                             │
│  • Security (dependency, secrets, optional SAST)                  │
│  • SBOM                                                          │
│  • Container build → Trivy scan → Push to ACR (tag = BuildId)     │
│  • Update charts/banking-platform/values-nonprod.yaml            │
│    with global.imageTag = BuildId                                 │
│  • Git commit & push                                             │
└─────────────────────────────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────────────────────────────┐
│  ARGOCD                                                          │
│  • Watches repo (main); syncPolicy: automated, selfHeal, prune    │
│  • Sees change in values-nonprod.yaml                            │
│  • Syncs banking-apps-nonprod (Helm: values.yaml + values-nonprod)│
│  • Applies new Deployment spec (new image tag) to cluster         │
└─────────────────────────────────────────────────────────────────┘
        │
        ▼
  In NonProd: new pods roll out (Deployment update).
  In Prod (when canary enabled): Flagger runs canary → auto promote or rollback.
```

**No manual step** after “merge to main” for NonProd: pipeline updates Git → ArgoCD syncs → new version is live.

---

## 4. Production – Zero-Touch After “Release” (Optional Approval)

For **production** the same mechanism applies, but typically:

1. **Option A (fully zero-touch prod):**  
   Pipeline also updates a prod values file (e.g. `values-prod.yaml` or a prod-specific overlay) and pushes; ArgoCD syncs `banking-apps-prod`; Flagger runs canary and auto-promotes or rollbacks.

2. **Option B (one approval):**  
   A **release pipeline** or manual step updates the **prod** image tag in Git (e.g. set `RELEASE_TAG` and run CD pipeline). After that, ArgoCD syncs and Flagger canaries—**zero-touch from that point**.

In this repo:

- **NonProd**: Pipeline updates `values-nonprod.yaml` and pushes → **fully zero-touch**.
- **Prod**: Image tag is in `values-prod.yaml` (e.g. `v1.0.0`). To release, either run the **CD pipeline** with `RELEASE_TAG=<buildId>` (or update `values-prod.yaml` in Git); then ArgoCD + Flagger handle the rest (**zero-touch after that**).

---

## 5. What Is Wired in This Repo

| Component | Status | Notes |
|-----------|--------|--------|
| **Pipeline updates Git (NonProd)** | ✅ | Build pipeline updates `values-nonprod.yaml` with `global.imageTag` and pushes. |
| **ArgoCD auto-sync** | ✅ | All apps (including banking-apps-nonprod/prod) use `syncPolicy.automated` (prune, selfHeal). |
| **Helm chart** | ✅ | `charts/banking-platform`; nonprod uses `values.yaml` + `values-nonprod.yaml`; chart uses `global.imageTag` when set. |
| **Flagger** | ✅ | Canary resources for prod (e.g. accounts-service, api-gateway); need mesh + metrics. |
| **Istio / Linkerd** | ✅ | ArgoCD apps install mesh; chart supports both via `mesh.provider`. |
| **Observability** | ✅ | ArgoCD app for observability stack; Flagger needs Prometheus (or Linkerd Viz) for metrics. |
| **Flux** | ✅ | Optional; see `docs/17-GitOps-Flux.md`; same idea: Git is source of truth, Flux syncs. |

---

## 6. Prerequisites for Zero-Touch to Work

1. **Repo and pipeline**: Pipeline has **write access** to the Git repo (e.g. PAT or OAuth) so it can push the updated `values-nonprod.yaml`.
2. **ArgoCD**: Points to the **same repo and branch** (e.g. `main`) and path `charts/banking-platform` with value files including `values-nonprod.yaml` for nonprod.
3. **Order of sync**: Platform components (Istio/Linkerd, Flagger, Observability) are deployed **before** banking apps (e.g. via ArgoCD sync waves or app-of-apps order) so that mesh and metrics exist when Flagger runs canary.
4. **Flagger (prod)**: Canary is enabled in prod values (`canary.enabled: true`); Prometheus (or Linkerd Viz) is running so Flagger can query success rate and latency.

---

## 7. Summary

- **NonProd**: **Fully zero-touch**. Merge to main → pipeline builds, pushes image, updates `values-nonprod.yaml`, pushes Git → ArgoCD syncs → new version in cluster.
- **Prod**: **Zero-touch after release**. Update prod image tag (via CD pipeline or manual change in Git) → ArgoCD syncs → Flagger canary → automatic promote or rollback.
- **Pipelines** never run `kubectl`; **ArgoCD/Flux** apply from Git; **Flagger** automates canary; **Istio/Linkerd** provide traffic and metrics; **Observability** supplies metrics; **Helm** packages the app. Together they form a zero-touch deployment chain.
