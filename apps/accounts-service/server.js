const express = require('express');
const app = express();
const port = process.env.SERVER_PORT || 8080;

const APP_VERSION = process.env.APP_VERSION || '1.0.0';

// Demo: mock accounts for client presentation
const MOCK_ACCOUNTS = [
  { id: 'ACC001', name: 'Primary Checking', balance: 12540.50, currency: 'USD', type: 'checking' },
  { id: 'ACC002', name: 'Savings', balance: 48200.00, currency: 'USD', type: 'savings' },
  { id: 'ACC003', name: 'Money Market', balance: 150000.00, currency: 'USD', type: 'money-market' },
];

app.use(express.json());

app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok', service: 'accounts-service', version: APP_VERSION });
});

app.get('/ready', (req, res) => {
  res.status(200).json({ ready: true });
});

app.get('/api/accounts', (req, res) => {
  res.json({
    accounts: MOCK_ACCOUNTS,
    totalBalance: MOCK_ACCOUNTS.reduce((s, a) => s + a.balance, 0),
    currency: 'USD',
  });
});

app.get('/api/accounts/:id', (req, res) => {
  const account = MOCK_ACCOUNTS.find(a => a.id === req.params.id);
  if (!account) return res.status(404).json({ error: 'Account not found' });
  res.json(account);
});

app.get('/api/info', (req, res) => {
  res.json({
    service: 'accounts-service',
    version: APP_VERSION,
    endpoints: ['/health', '/ready', '/api/accounts', '/api/accounts/:id', '/api/info'],
  });
});

if (require.main === module) {
  app.listen(port, '0.0.0.0', () => {
    console.log(`accounts-service v${APP_VERSION} listening on ${port}`);
  });
}
module.exports = app;
