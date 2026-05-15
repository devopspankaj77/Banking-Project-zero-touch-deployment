# Velero – backup and restore

Velero backs up cluster resources and optionally persistent volumes. Deploy the Argo CD app **velero** first, then configure **Schedule** and storage (e.g. Azure Blob).

## Prerequisites

- Azure Storage account and blob container for Velero backups.
- Identity with access to that storage (e.g. managed identity or storage account key in a Secret).

## Configuration

- **credentials-velero** Secret: create manually or via pipeline with Azure storage credentials (see Velero docs for Azure).
- **Schedule**: example in `schedule-daily.yaml` (daily backup, retain 7 days). Adjust retention and cron as needed.

## Alternative: Azure Backup for AKS

For managed backup, use **Azure Backup for AKS** (enable in Terraform or portal) instead of or in addition to Velero.
