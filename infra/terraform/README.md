# Terraform – Enterprise structure

## Layout (enterprise layers)

```
infra/terraform/
├── modules/                    # Reusable modules (no env-specific values)
│   ├── networking/hub
│   ├── networking/spoke
│   ├── firewall
│   ├── bastion
│   ├── aks
│   ├── key-vault
│   ├── sql
│   ├── redis
│   ├── storage
│   ├── acr
│   └── monitoring
├── environments/
│   ├── connectivity/           # Layer 1: Hub VNet, Firewall, Bastion
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf (optional)
│   │   ├── terraform.tfvars.example
│   │   └── backend.tf.example
│   ├── prod/                   # Layer 2: Workload (Spoke, AKS, data)
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   ├── terraform.tfvars.example
│   │   └── backend.tf.example
│   └── nonprod/
│       ├── main.tf
│       ├── variables.tf
│       ├── terraform.tfvars.example
│       └── backend.tf.example
└── README.md (this file)
```

## Deploy order

1. **Backend**: Create Azure Storage account and container for state. Copy `backend.tf.example` to `backend.tf` and run `terraform init -backend-config=...`.
2. **Connectivity** (hub): `cd environments/connectivity`, copy `terraform.tfvars.example` to `terraform.tfvars`, adjust, then `terraform plan` / `apply`.
3. **Prod** (or nonprod): `cd environments/prod`, copy `terraform.tfvars.example` to `terraform.tfvars`, set `sql_admin_password` (e.g. via `TF_VAR_sql_admin_password` or in tfvars with care), then `terraform plan` / `apply`.

## Variables and secrets

- All input values are declared in each environment’s `variables.tf`.
- Sample values live in `terraform.tfvars.example`; copy to `terraform.tfvars` and never commit real `terraform.tfvars` if it contains secrets.
- For secrets (e.g. `sql_admin_password`): use environment variables (`TF_VAR_sql_admin_password`) or a secret store (e.g. Azure Key Vault + terraform backend or pipeline).

## Naming

- Resource groups: `rg-<name_prefix>-<environment>-<region>`.
- Resources follow CAF-style naming (see docs/03-Low-Level-Architecture.md).
