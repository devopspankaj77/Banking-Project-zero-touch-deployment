# Banking Platform – Applications (demo-ready)

Frontend, three Node.js microservices, and optional **database** and **Redis** for a full online payment flow.

## Components

| Component | Role |
|-----------|------|
| **Frontend** | Single-page UI in `apps/frontend/` (and served from API gateway at `/`). Tabs: My Accounts, Transactions, **Make a Transfer** with confirmation message. |
| **API Gateway** | Serves the frontend static files and proxies `/api/*` to accounts-service and transactions-service. |
| **Accounts Service** | Mock accounts (id, name, balance, currency). Can be backed by Azure SQL when `DATABASE_URL` is set. |
| **Transactions Service** | Lists transactions and **POST /api/transfers** for the payment flow. Uses in-memory store by default; optional **Redis** (confirmation cache) and **Azure SQL** (persistence) when configured. |
| **Database** | Sample schema in `apps/database/schema.sql` for Azure SQL (accounts + transactions tables). |
| **Redis** | Optional. When `REDIS_URL` / `REDIS_CONNECTION_STRING` is set, transactions-service caches payment confirmation ids in Redis. |

## Online payment flow (message + confirmation)

1. User opens the **frontend** at `http://localhost:8080` (or ingress URL).
2. **My Accounts** – lists accounts (mock or from DB).
3. **Transactions** – lists recent transactions (mock + any transfers created in-session).
4. **Make a Transfer** – user selects From account, To account, amount, optional description → **Submit Transfer**.
5. Backend **POST /api/transfers** creates debit/credit pair, returns **confirmation id** and success **message**.
6. Frontend shows: **"Payment confirmed. Confirmation: CONF-xxx. Transfer of X USD from A to B completed successfully."**
7. If Redis is configured, the confirmation is also stored in Redis (e.g. for idempotency or audit).

## Quick run (local demo)

```bash
# Terminal 1 – accounts (port 8081)
cd apps/accounts-service && npm ci && SERVER_PORT=8081 node server.js

# Terminal 2 – transactions (port 8082)
cd apps/transactions-service && npm ci && SERVER_PORT=8082 node server.js

# Terminal 3 – API gateway (port 8080) – serves frontend + APIs
cd apps/api-gateway && npm ci && npm start
```

Then open:

- **http://localhost:8080** – **Frontend**: My Accounts, Transactions, Make a Transfer (full payment flow with confirmation)
- **http://localhost:8080/api/accounts** – Mock accounts (JSON)
- **http://localhost:8080/api/transactions** – Mock transactions (JSON)
- **POST http://localhost:8080/api/transfers** – Body: `{ "fromAccountId", "toAccountId", "amount", "description?" }` → returns `confirmationId`, `message`, `status: "completed"`

## What to show in a client demo

1. **Frontend** – Open `http://localhost:8080`. Use **My Accounts** and **Transactions**, then **Make a Transfer** (from/to, amount, description) and submit to see the **confirmation message**.
2. **Backend** – API Gateway → Accounts + Transactions services; transfer API returns confirmation id and message.
3. **Data** – Mock by default; with Azure SQL (schema in `apps/database/schema.sql`) and Redis (via Key Vault → ESO secrets), the same app uses **database** and **Redis cache** when deployed with `redis-credentials` / `db-credentials` secrets.

In-cluster, the same app is exposed via Istio/Linkerd and (optionally) Flagger canary; the gateway uses in-cluster service URLs.

## Tests

From repo root:

```bash
cd apps/accounts-service && npm test
cd apps/transactions-service && npm test
cd apps/api-gateway && npm test
```

## Build and deploy

- **Docker**: Each service has a `Dockerfile`. Build and push to your ACR.
- **Helm**: Use `charts/banking-platform` with values for image registry and tag; Argo CD or Flux syncs from Git.
