class AppError extends Error {
  constructor(statusCode, message, code = null) {
    super(message);
    this.statusCode = statusCode;
    this.code = code;
  }
}

function errorHandler(err, req, res, next) {
  const status = err.statusCode || 500;
  const payload = {
    error: err.message || 'Internal server error.'
  };

  if (err.code) {
    payload.code = err.code;
  }

  // PostgreSQL unique violation / foreign key violation mapping
  if (err.code === '23505') {
    return res.status(409).json({ error: 'A record with this unique identifier already exists.' });
  }
  if (err.code === '23503') {
    return res.status(400).json({ error: 'Referenced record does not exist.' });
  }

  if (status >= 500) {
    console.error(`[${req.method} ${req.originalUrl}]`, err);
  }

  res.status(status).json(payload);
}

module.exports = { AppError, errorHandler };
