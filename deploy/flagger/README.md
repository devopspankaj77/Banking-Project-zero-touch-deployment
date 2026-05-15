# Flagger Installation

Install Flagger for Istio in the cluster (e.g. from Azure DevOps or manually):

```bash
helm repo add flagger https://flagger.app
helm install flagger flagger/flagger \
  --namespace istio-system \
  --set meshProvider=istio \
  --set metricsServer=http://prometheus.observability:9090
```

Canary resources for production are defined in `deploy/overlays/prod/canary-*.yaml` and deployed with the banking-apps-prod ArgoCD application.
