# cert-manager – TLS certificates in cluster

cert-manager issues and renews certificates (e.g. for Istio Gateway, Ingress). Deploy the Argo CD app **cert-manager** first, then apply **ClusterIssuer** and **Certificate** as needed.

## ClusterIssuer

- **letsencrypt-prod** – use for production (rate limits apply).
- **selfsigned-issuer** – for testing or internal TLS.

## Certificate

- Example **Certificate** in `certificate-ingress.yaml` requests a TLS cert for a host; update `dnsNames` and `secretName`. Istio Gateway can reference `secretName` via `credentialName`.

## Order

1. Install cert-manager (Argo CD app `cert-manager`).
2. Apply ClusterIssuer(s).
3. Apply Certificate(s); cert-manager will create the Secret. Reference that Secret in Istio Gateway or Ingress.
