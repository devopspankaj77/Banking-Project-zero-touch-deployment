# Image Signing (Cosign) and ACR Content Trust

## Pipeline

The build pipeline includes an optional **Cosign** step (runs when variable `SignImages` is set to `true`). After pushing to ACR, images can be signed so only trusted images are deployable.

## Setup

1. **Key pair** (or keyless with Fulcio):
   - Generate: `cosign generate-key-pair`
   - Store the private key in Azure DevOps **variable group** as a secret (e.g. `COSIGN_PRIVATE_KEY`); set `COSIGN_PASSWORD` if the key is password-protected.
   - Or use **keyless signing** with Fulcio (no key in pipeline).

2. **Pipeline variable**: Add `SignImages = true` (and `COSIGN_PRIVATE_KEY` / `COSIGN_PASSWORD` or keyless config) to the variable group.

3. **Uncomment** the `cosign sign` line in `azure-pipelines-build-scan.yml` and set the correct image reference (e.g. `$(ACR_LOGIN_SERVER)/$(Service):$(imageTag)`).

## ACR content trust (optional)

To enforce that only signed images can be pulled:

- Use **ACR Tasks** with a step that runs `cosign verify` before deploy, or
- Use **Azure Policy** or admission controller that verifies image signature before allowing the pod.

Verification example:

```bash
cosign verify --certificate-identity=... --certificate-oidc-issuer=... $(ACR_LOGIN_SERVER)/accounts-service:v1.0.0
```

## Notation (alternative)

Azure ACR supports **Notation** as well. You can use `notation sign` and `notation verify` instead of Cosign if your org standardizes on Notation.
