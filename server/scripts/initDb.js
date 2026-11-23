const fs = require('fs');
const path = require('path');
const db = require('../src/config/db');

async function init() {
  const schemaPath = path.resolve(__dirname, '../../database/schema.sql');
  const seedPath = path.resolve(__dirname, '../../database/seed.sql');

  const schemaSql = fs.readFileSync(schemaPath, 'utf8');
  const seedSql = fs.readFileSync(seedPath, 'utf8');

  console.log('Applying database/schema.sql ...');
  await db.query(schemaSql);
  console.log('Schema applied successfully.');

  console.log('Applying database/seed.sql ...');
  await db.query(seedSql);
  console.log('Seed data applied successfully.');

  await db.pool.end();
}

init().catch((err) => {
  console.error('Database initialization failed:', err.message);
  process.exit(1);
});
