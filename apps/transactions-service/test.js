const assert = require('assert');
const app = require('./server');
assert(app && typeof app.get === 'function');
console.log('transactions-service tests passed');
process.exit(0);
