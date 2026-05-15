const express = require('express');
const path = require('path');
const axios = require('axios');
const app = express();
const port = process.env.SERVER_PORT || 8080;

const APP_VERSION = process.env.APP_VERSION || '1.0.0';
const ACCOUNTS_URL = process.env.ACCOUNTS_SERVICE_URL || 'http://localhost:8081';
const TRANSACTIONS_URL = process.env.TRANSACTIONS_SERVICE_URL || 'http://localhost:8082';

app.use(express.json());

app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok', service: 'api-gateway', version: APP_VERSION });
});

app.get('/ready', (req, res) => {
  res.status(200).json({ ready: true });
});

app.get('/api/info', (req, res) => {
  res.json({
    service: 'api-gateway',
    version: APP_VERSION,
    endpoints: {
      accounts: '/api/accounts',
      transactions: '/api/transactions',
      transfers: 'POST /api/transfers',
      health: '/health',
    },
    frontend: '/ (My Accounts, Transactions, Make a Transfer)',
  });
});

app.get('/api/accounts', async (req, res) => {
  try {
    const r = await axios.get(`${ACCOUNTS_URL}/api/accounts`, { timeout: 5000 });
    res.json(r.data);
  } catch (e) {
    res.status(502).json({
      error: 'accounts-service unavailable',
      detail: process.env.NODE_ENV === 'development' ? e.message : undefined,
    });
  }
});

app.get('/api/accounts/:id', async (req, res) => {
  try {
    const r = await axios.get(`${ACCOUNTS_URL}/api/accounts/${req.params.id}`, { timeout: 5000 });
    res.json(r.data);
  } catch (e) {
    if (e.response?.status === 404) return res.status(404).json(e.response.data);
    res.status(502).json({ error: 'accounts-service unavailable' });
  }
});

app.get('/api/transactions', async (req, res) => {
  try {
    const r = await axios.get(`${TRANSACTIONS_URL}/api/transactions`, {
      timeout: 5000,
      params: req.query,
    });
    res.json(r.data);
  } catch (e) {
    res.status(502).json({
      error: 'transactions-service unavailable',
      detail: process.env.NODE_ENV === 'development' ? e.message : undefined,
    });
  }
});

app.get('/api/transactions/:id', async (req, res) => {
  try {
    const r = await axios.get(`${TRANSACTIONS_URL}/api/transactions/${req.params.id}`, { timeout: 5000 });
    res.json(r.data);
  } catch (e) {
    if (e.response?.status === 404) return res.status(404).json(e.response.data);
    res.status(502).json({ error: 'transactions-service unavailable' });
  }
});

app.post('/api/transfers', async (req, res) => {
  try {
    const r = await axios.post(`${TRANSACTIONS_URL}/api/transfers`, req.body, {
      timeout: 10000,
      headers: { 'Content-Type': 'application/json' },
    });
    res.status(r.status).json(r.data);
  } catch (e) {
    if (e.response) {
      return res.status(e.response.status).json(e.response.data || { error: 'Transfer failed' });
    }
    res.status(502).json({ error: 'transactions-service unavailable' });
  }
});

app.use(express.static(path.join(__dirname, 'public')));

if (require.main === module) {
  app.listen(port, '0.0.0.0', () => {
    console.log(`api-gateway v${APP_VERSION} listening on ${port}`);
  });
}
module.exports = app;
