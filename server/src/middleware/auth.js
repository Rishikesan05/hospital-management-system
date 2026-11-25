const jwt = require('jsonwebtoken');
const config = require('../config/env');
const userRepository = require('../repositories/userRepository');

async function authenticate(req, res, next) {
  try {
    const authHeader = req.headers.authorization || '';
    const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : null;

    if (!token) {
      return res.status(401).json({ error: 'Authentication required.' });
    }

    const payload = jwt.verify(token, config.jwtSecret);
    const user = await userRepository.findUserById(payload.sub);

    if (!user || !user.is_active) {
      return res.status(401).json({ error: 'User account is inactive or unavailable.' });
    }

    // Automatic session timeout enforcement (PDF Section 4.2)
    if (user.last_activity_at) {
      const idleMs = Date.now() - new Date(user.last_activity_at).getTime();
      const limitMs = config.sessionTimeoutMinutes * 60 * 1000;
      if (idleMs > limitMs) {
        return res.status(401).json({
          error: 'Session expired due to inactivity.',
          code: 'SESSION_TIMEOUT'
        });
      }
    }

    await userRepository.touchActivity(user.id);

    req.user = {
      id: user.id,
      username: user.username,
      fullName: user.full_name,
      roleId: user.role_id,
      role: user.role_name,
      permissions: user.permissions || {},
      employeeId: user.employee_id
    };

    next();
  } catch (err) {
    if (err.name === 'TokenExpiredError' || err.name === 'JsonWebTokenError') {
      return res.status(401).json({ error: 'Invalid or expired session token.' });
    }
    next(err);
  }
}

module.exports = { authenticate };
