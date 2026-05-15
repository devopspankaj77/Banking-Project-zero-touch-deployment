const express = require('express');
const app = express();
const port = process.env.SERVER_PORT || 8080;

const APP_VERSION = process.env.APP_VERSION || '1.0.0';
const REDIS_URL = process.env.REDIS_URL || process.env.REDIS_CONNECTION_STRING;

// Demo: mock recent transactions (seed)
const MOCK_TRANSACTIONS = [
  { id: 'TXN001', accountId: 'ACC001', amount: -150.00, currency: 'USD', description: 'POS Purchase', date: '2025-03-14T10:30:00Z', type: 'debit' },
  { id: 'TXN002', accountId: 'ACC001', amount: 2500.00, currency: 'USD', description: 'Salary Credit', date: '2025-03-12T00:00:00Z', type: 'credit' },
  { id: 'TXN003', accountId: 'ACC002', amount: -50.00, currency: 'USD', description: 'Transfer to ACC001', date: '2025-03-11T14:20:00Z', type: 'debit' },
  { id: 'TXN004', accountId: 'ACC001', amount: -25.99, currency: 'USD', description: 'Subscription', date: '2025-03-10T08:00:00Z', type: 'debit' },
  { id: 'TXN005', accountId: 'ACC002', amount: 100.00, currency: 'USD', description: 'Interest', date: '2025-03-09T00:00:00Z', type: 'credit' },
];

// In-memory store for new transfers (when no DB); in production use Azure SQL
const transferStore = [];
let txnIdCounter = 100;

// Optional Redis client for confirmation cache (e.g. last payment id)
let redisClient = null;
if (REDIS_URL) {
  try {
    const Redis = require('ioredis');
    redisClient = new Redis(REDIS_URL, { maxRetriesPerRequest: 2 });
    redisClient.on('error', () => { redisClient = null; });
  } catch (e) {
    redisClient = null;
  }
}

app.use(express.json());

app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok', service: 'transactions-service', version: APP_VERSION });
});

app.get('/ready', (req, res) => {
  res.status(200).json({ ready: true });
});

function allTransactions() {
  return [...MOCK_TRANSACTIONS, ...transferStore].sort((a, b) => new Date(b.date) - new Date(a.date));
}

app.get('/api/transactions', (req, res) => {
  const limit = Math.min(parseInt(req.query.limit, 10) || 20, 100);
  const list = allTransactions().slice(0, limit);
  res.json({ transactions: list, count: list.length });
});

app.get('/api/transactions/:id', (req, res) => {
  const txn = allTransactions().find(t => t.id === req.params.id);
  if (!txn) return res.status(404).json({ error: 'Transaction not found' });
  res.json(txn);
});

// POST /api/transfers – online payment/transfer flow with confirmation
app.post('/api/transfers', async (req, res) => {
  const { fromAccountId, toAccountId, amount, description } = req.body || {};
  if (!fromAccountId || !toAccountId || amount == null || amount <= 0) {
    return res.status(400).json({
      error: 'Invalid request',
      message: 'fromAccountId, toAccountId and positive amount are required',
    });
  }
  if (fromAccountId === toAccountId) {
    return res.status(400).json({ error: 'Invalid request', message: 'From and To accounts must be different.' });
  }

  const confirmationId = `CONF-${Date.now()}-${Math.random().toString(36).slice(2, 9)}`;
  const date = new Date().toISOString();
  const desc = description || 'Transfer';

  const debit = {
    id: `TXN${++txnIdCounter}`,
    accountId: fromAccountId,
    amount: -Number(amount),
    currency: 'USD',
    description: `Transfer to ${toAccountId}: ${desc}`,
    date,
    type: 'debit',
    confirmationId,
  };
  const credit = {
    id: `TXN${++txnIdCounter}`,
    accountId: toAccountId,
    amount: Number(amount),
    currency: 'USD',
    description: `Transfer from ${fromAccountId}: ${desc}`,
    date,
    type: 'credit',
    confirmationId,
  };
  transferStore.push(debit, credit);

  if (redisClient) {
    try {
      await redisClient.setex(`payment:${confirmationId}`, 86400, JSON.stringify({ fromAccountId, toAccountId, amount, date }));
    } catch (e) {
      // ignore
    }
  }

  res.status(201).json({
    confirmationId,
    status: 'completed',
    message: `Transfer of ${Number(amount).toFixed(2)} USD from ${fromAccountId} to ${toAccountId} completed successfully.`,
    fromAccountId,
    toAccountId,
    amount: Number(amount),
    currency: 'USD',
    date,
  });
});

app.get('/api/info', (req, res) => {
  res.json({
    service: 'transactions-service',
    version: APP_VERSION,
    endpoints: ['/health', '/ready', '/api/transactions', '/api/transactions/:id', '/api/transfers (POST)', '/api/info'],
    redis: !!redisClient,
  });
});

if (require.main === module) {
  app.listen(port, '0.0.0.0', () => {
    console.log(`transactions-service v${APP_VERSION} listening on ${port}`);
  });
}
module.exports = app;
