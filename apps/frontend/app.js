(function () {
  const API_BASE = ''; // same origin (api-gateway)

  function showPanel(name) {
    document.querySelectorAll('[id^="panel-"]').forEach(el => el.classList.add('hidden'));
    document.querySelectorAll('.tabs button').forEach(el => el.classList.remove('active'));
    const panel = document.getElementById('panel-' + name);
    const btn = document.querySelector('.tabs button[data-tab="' + name + '"]');
    if (panel) panel.classList.remove('hidden');
    if (btn) btn.classList.add('active');
    if (name === 'accounts') loadAccounts();
    if (name === 'transactions') loadTransactions();
    if (name === 'transfer') fillTransferAccounts();
  }

  function loadAccounts() {
    const el = document.getElementById('accounts-list');
    el.innerHTML = 'Loading…';
    fetch(API_BASE + '/api/accounts')
      .then(r => r.json())
      .then(data => {
        if (data.accounts && data.accounts.length) {
          el.innerHTML = `
            <table>
              <thead><tr><th>Account</th><th>Type</th><th>Balance</th><th>Currency</th></tr></thead>
              <tbody>
                ${data.accounts.map(a => `
                  <tr>
                    <td><strong>${a.name}</strong> (${a.id})</td>
                    <td>${a.type || '-'}</td>
                    <td class="amount">${Number(a.balance).toLocaleString('en-US', { minimumFractionDigits: 2 })}</td>
                    <td>${a.currency}</td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
            <p><strong>Total balance:</strong> ${Number(data.totalBalance || 0).toLocaleString('en-US', { minimumFractionDigits: 2 })} ${data.currency || 'USD'}</p>
          `;
        } else {
          el.innerHTML = '<p>No accounts.</p>';
        }
      })
      .catch(() => { el.innerHTML = '<p class="message error">Could not load accounts.</p>'; });
  }

  function loadTransactions() {
    const el = document.getElementById('transactions-list');
    el.innerHTML = 'Loading…';
    fetch(API_BASE + '/api/transactions')
      .then(r => r.json())
      .then(data => {
        const list = data.transactions || [];
        if (list.length) {
          el.innerHTML = `
            <table>
              <thead><tr><th>Date</th><th>Description</th><th>Account</th><th>Amount</th><th>Type</th></tr></thead>
              <tbody>
                ${list.map(t => {
                  const amt = Number(t.amount);
                  const cls = amt >= 0 ? 'credit' : 'debit';
                  const date = t.date ? new Date(t.date).toLocaleString() : '-';
                  return `<tr>
                    <td>${date}</td>
                    <td>${t.description || '-'}</td>
                    <td>${t.accountId || '-'}</td>
                    <td class="amount ${cls}">${amt >= 0 ? '+' : ''}${amt.toFixed(2)}</td>
                    <td>${t.type || '-'}</td>
                  </tr>`;
                }).join('')}
              </tbody>
            </table>
          `;
        } else {
          el.innerHTML = '<p>No transactions.</p>';
        }
      })
      .catch(() => { el.innerHTML = '<p class="message error">Could not load transactions.</p>'; });
  }

  function fillTransferAccounts() {
    const from = document.querySelector('#transfer-form select[name="fromAccountId"]');
    const to = document.querySelector('#transfer-form select[name="toAccountId"]');
    fetch(API_BASE + '/api/accounts')
      .then(r => r.json())
      .then(data => {
        const accounts = data.accounts || [];
        const opts = accounts.map(a => `<option value="${a.id}">${a.name} (${a.id})</option>`).join('');
        from.innerHTML = '<option value="">Select account</option>' + opts;
        to.innerHTML = '<option value="">Select account</option>' + opts;
      })
      .catch(() => {});
  }

  document.getElementById('transfer-form').addEventListener('submit', function (e) {
    e.preventDefault();
    const msgEl = document.getElementById('transfer-message');
    msgEl.classList.add('hidden');
    const from = this.fromAccountId.value;
    const to = this.toAccountId.value;
    const amount = parseFloat(this.amount.value);
    const description = this.description.value || 'Transfer';
    if (from === to) {
      msgEl.textContent = 'From and To accounts must be different.';
      msgEl.className = 'message error';
      msgEl.classList.remove('hidden');
      return;
    }
    if (amount <= 0) {
      msgEl.textContent = 'Amount must be greater than 0.';
      msgEl.className = 'message error';
      msgEl.classList.remove('hidden');
      return;
    }
    msgEl.textContent = 'Processing…';
    msgEl.className = 'message';
    msgEl.classList.remove('hidden');
    fetch(API_BASE + '/api/transfers', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ fromAccountId: from, toAccountId: to, amount, description }),
    })
      .then(r => r.json())
      .then(data => {
        if (data.confirmationId || data.status === 'completed') {
          msgEl.innerHTML = `<strong>Payment confirmed.</strong><br>Confirmation: ${data.confirmationId || 'N/A'}. ${data.message || 'Transfer completed successfully.'}`;
          msgEl.className = 'message success';
          this.amount.value = '';
          this.description.value = '';
          loadTransactions();
        } else {
          msgEl.textContent = data.message || data.error || 'Transfer could not be completed.';
          msgEl.className = 'message error';
        }
        msgEl.classList.remove('hidden');
      })
      .catch(() => {
        msgEl.textContent = 'Network error. Please try again.';
        msgEl.className = 'message error';
        msgEl.classList.remove('hidden');
      });
  });

  document.querySelectorAll('.tabs button').forEach(btn => {
    btn.addEventListener('click', () => showPanel(btn.getAttribute('data-tab')));
  });
  showPanel('accounts');
})();
