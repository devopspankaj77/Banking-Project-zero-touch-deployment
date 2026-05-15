# Database schema (Azure SQL)

Sample schema for the banking platform when using **Azure SQL** as the backing store.

## Tables

- **Accounts** – `Id`, `CustomerId`, `Name`, `Type`, `Currency`, `Balance`, timestamps.
- **Transactions** – `Id`, `AccountId`, `Amount`, `Currency`, `Type`, `Description`, `RelatedAccountId`, `ConfirmationId`, `CreatedAt`.

## Usage

1. Create an Azure SQL server and database (e.g. via Terraform in this repo).
2. Store the connection string in **Azure Key Vault** (e.g. secret name `db-connection-string`).
3. Use **External Secrets Operator** to sync into a Kubernetes secret (e.g. `db-credentials` with key `connection-string`) in the `banking` namespace.
4. In the Helm chart, set `transactionsService.databaseSecretName: "db-credentials"` (and optionally wire accounts-service to the same DB).
5. Run this schema against the database (e.g. with `sqlcmd` or Azure Data Studio):

   ```bash
   sqlcmd -S your-server.database.windows.net -d BankingDb -U user -P pass -i apps/database/schema.sql
   ```

The application currently uses **mock data** when no `DATABASE_URL` is set; when the env var is present (from the secret above), services can be extended to read/write accounts and transactions from Azure SQL.
