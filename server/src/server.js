const app = require('./app');
const config = require('./config/env');
const db = require('./config/db');

async function start() {
  try {
    const now = await db.checkConnection();
    console.log(`PostgreSQL connected (${now.toISOString()})`);
  } catch (err) {
    console.warn(`PostgreSQL connection warning: ${err.message}`);
    console.warn('Configure DATABASE_URL in server/.env and run "npm run db:init" to initialize the database.');
  }

  app.listen(config.port, () => {
    console.log(`SLTCARE HMS API listening on http://localhost:${config.port}`);
  });
}

start();
