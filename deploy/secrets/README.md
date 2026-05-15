# Secrets: External Secrets Operator (ESO) + Azure Key Vault

Deploy **External Secrets Operator** first (see Argo CD app `external-secrets`), then apply **ClusterSecretStore** and **ExternalSecret** so app secrets come from Key Vault, not Git.

## Prerequisites

- Azure Key Vault with secrets (e.g. `db-connection-string`, `redis-connection-string`).
- Identity for ESO to read Key Vault: **workload identity** (recommended) or **service principal** (secret in `external-secrets` namespace).

## ClusterSecretStore (Azure Key Vault)

- **ClusterSecretStore** in `deploy/secrets/cluster-secret-store.yaml` references your Key Vault and tenant. Use workload identity (audience, serviceAccountRef) or auth with secretRef (clientId, clientSecret).
- Create the secret or workload identity in the cluster before syncing.

## ExternalSecret (example)

- **ExternalSecret** in `deploy/secrets/banking-external-secrets.yaml` syncs Key Vault keys into a Kubernetes Secret `db-credentials` in namespace `banking`. Apps reference this Secret by name.

## Order

1. Install ESO (Argo CD app or `helm install external-secrets external-secrets/external-secrets -n external-secrets`).
2. Configure Azure identity (workload identity or SP) and grant **Key Vault Secrets User** on the vault.
3. Apply ClusterSecretStore (update vault name, tenant, identity).
4. Apply ExternalSecret(s); ESO will create/update the target Secret.
