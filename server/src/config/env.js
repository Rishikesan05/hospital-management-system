const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '../../.env') });

const config = {
  port: Number(process.env.PORT) || 4000,
  nodeEnv: process.env.NODE_ENV || 'development',
  databaseUrl: process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5432/sltcare_hms',
  dbSsl: process.env.DB_SSL === 'true' || (process.env.DATABASE_URL || '').includes('supabase.co'),
  jwtSecret: process.env.JWT_SECRET || 'sltcare-dev-secret-change-in-production',
  sessionTimeoutMinutes: Number(process.env.SESSION_TIMEOUT_MINUTES) || 15,
  corsOrigin: process.env.CORS_ORIGIN || '*'
};

module.exports = config;
