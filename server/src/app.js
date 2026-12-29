const path = require('path');
const fs = require('fs');
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');

const config = require('./config/env');
const db = require('./config/db');
const authRoutes = require('./routes/authRoutes');
const hmsRoutes = require('./routes/hmsRoutes');
const { errorHandler } = require('./middleware/errorHandler');

const app = express();

app.use(helmet({ contentSecurityPolicy: false }));
app.use(cors({ origin: config.corsOrigin === '*' ? true : config.corsOrigin.split(',') }));
app.use(express.json({ limit: '5mb' }));
if (config.nodeEnv !== 'test') {
  app.use(morgan('dev'));
}

// Health check
app.get('/api/health', async (req, res) => {
  try {
    const dbTime = await db.checkConnection();
    res.json({ status: 'ok', service: 'sltcare-hms-api', database: 'connected', dbTime });
  } catch (err) {
    res.status(503).json({ status: 'degraded', service: 'sltcare-hms-api', database: err.message });
  }
});

// REST API routes
app.use('/api/auth', authRoutes);
app.use('/api', hmsRoutes);

// Serve compiled Flutter Web build in production when present
const webBuildDir = path.resolve(__dirname, '../../client/build/web');
if (fs.existsSync(webBuildDir)) {
  app.use(express.static(webBuildDir, { maxAge: '1h' }));
  app.get('*', (req, res, next) => {
    if (req.path.startsWith('/api/')) return next();
    res.sendFile(path.join(webBuildDir, 'index.html'));
  });
}

app.use(errorHandler);

module.exports = app;
