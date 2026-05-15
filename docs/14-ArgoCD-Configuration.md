# ArgoCD Configuration
## Applications, Projects, and Sync Strategy

**Version:** 2.0

---

## 1. Installation

- ArgoCD installed in cluster (e.g. `argocd` namespace) via Helm or manifest.
- **Bootstrap**: Apply `app-of-apps` Application that points to Git repo path `argocd/applications` (directory of Application manifests). ArgoCD then creates all child Applications.

---

## 2. Application Definitions (Examples)

### 2.1 App of Apps (Root)

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: app-of-apps
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/org/banking-platform-deploy.git
    targetRevision: main
    path: argocd/applications
    directory:
      recurse: true
  destination:
    server: https://kubernetes.default.svc
    namespace: argocd
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
      - PruneLast=true
```

### 2.2 Istio

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: istio
  namespace: argocd
  annotations:
    argocd.argoproj.io/sync-wave: "0"
spec:
  project: default
  source:
    repoURL: https://github.com/istio/istio
    targetRevision: "1.20.0"
    path: manifests/charts/base
    helm:
      valueFiles: ["values.yaml"]
  destination:
    server: https://kubernetes.default.svc
    namespace: istio-system
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
```

### 2.3 Banking Apps (Prod – Helm)

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: banking-apps-prod
  namespace: argocd
  annotations:
    argocd.argoproj.io/sync-wave: "2"
spec:
  project: banking-platform
  source:
    repoURL: https://github.com/org/banking-platform-deploy.git
    targetRevision: main
    path: charts/banking-platform
    helm:
      valueFiles:
        - values.yaml
        - values-prod.yaml
      parameters:
        - name: accountsService.image.tag
          value: "v1.2.3"  # Overridden by Image Updater or pipeline
  destination:
    server: https://kubernetes.default.svc
    namespace: banking
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
```

### 2.4 Observability

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: observability
  namespace: argocd
  annotations:
    argocd.argoproj.io/sync-wave: "1"
spec:
  project: default
  source:
    repoURL: https://github.com/org/banking-platform-deploy.git
    targetRevision: main
    path: charts/observability
  destination:
    server: https://kubernetes.default.svc
    namespace: observability
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
```

### 2.5 Flagger (Controller)

- Flagger controller deployed via Helm (separate pipeline or ArgoCD Application pointing to Flagger Helm repo); **sync-wave** after Istio (e.g. "1").
- Canary CRs are part of banking-apps chart (prod values) so they deploy with the app.

---

## 3. Projects

- **default**: Platform (Istio, observability, ArgoCD).
- **banking-platform**: Restricts destinations to `banking` namespace and repo to `banking-platform-deploy`; limits cluster to `https://kubernetes.default.svc`.

```yaml
apiVersion: argoproj.io/v1alpha1
kind: AppProject
metadata:
  name: banking-platform
  namespace: argocd
spec:
  description: Banking application workloads
  sourceRepos:
    - https://github.com/org/banking-platform-deploy.git
  destinations:
    - namespace: banking
      server: https://kubernetes.default.svc
  clusterResourceWhitelist:
    - group: ''
      kind: Namespace
```

---

## 4. Sync Waves

| Wave | Application | Purpose |
|------|-------------|---------|
| 0 | istio (base + control plane) | CRDs and control plane first |
| 1 | flagger, observability | Flagger and Prometheus for canary |
| 2 | banking-apps-prod | Deployments, Services, Istio VS/DR, Canary CRs |

---

## 5. RBAC and SSO

- **RBAC**: ArgoCD RBAC configMap; give developers read-only; admins full.
- **SSO**: Integrate with Azure AD (OIDC or SAML) so users log in with corporate identity.
- **Repo credentials**: Store in ArgoCD secret or use SSH key / token with least privilege.

---

## 6. Image Updater (Optional)

- **ArgoCD Image Updater**: Watches ACR (or registry) for new image tags; updates ArgoCD Application spec (e.g. `accountsService.image.tag`) or commits back to Git (values-prod) so that next sync uses new image. Enables zero-touch when used with pipeline that only pushes images; Image Updater updates Git or Application.
