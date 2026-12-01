const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const config = require('../config/env');
const userRepository = require('../repositories/userRepository');
const { AppError } = require('../middleware/errorHandler');

async function login({ username, password }) {
  if (!username || !password) {
    throw new AppError(400, 'Username and password are required.');
  }

  const user = await userRepository.findUserByUsername(username.trim());
  if (!user || !user.is_active) {
    throw new AppError(401, 'Invalid username or password.');
  }

  const valid = await bcrypt.compare(password, user.password_hash);
  if (!valid) {
    throw new AppError(401, 'Invalid username or password.');
  }

  await userRepository.recordLogin(user.id);
  await userRepository.writeAuditLog({
    userId: user.id,
    actorName: user.full_name,
    actorRole: user.role_name,
    action: 'Signed in to workstation',
    recordRef: user.username
  });

  const token = jwt.sign(
    { sub: user.id, username: user.username, role: user.role_name },
    config.jwtSecret,
    { expiresIn: '8h' }
  );

  return {
    token,
    sessionTimeoutMinutes: config.sessionTimeoutMinutes,
    user: {
      id: user.id,
      username: user.username,
      fullName: user.full_name,
      role: user.role_name,
      permissions: user.permissions
    }
  };
}

async function logout(user) {
  await userRepository.clearActivity(user.id);
  await userRepository.writeAuditLog({
    userId: user.id,
    actorName: user.fullName,
    actorRole: user.role,
    action: 'Signed out of workstation',
    recordRef: user.username
  });
  return { message: 'Signed out successfully.' };
}

async function changePassword(user, { currentPassword, newPassword }) {
  if (!currentPassword || !newPassword) {
    throw new AppError(400, 'Current password and new password are required.');
  }
  if (newPassword.length < 8) {
    throw new AppError(400, 'New password must be at least 8 characters long.');
  }

  const dbUser = await userRepository.findUserById(user.id);
  const matches = await bcrypt.compare(currentPassword, dbUser.password_hash);
  if (!matches) {
    throw new AppError(400, 'Current password is incorrect.');
  }

  const hash = await bcrypt.hash(newPassword, 10);
  await userRepository.updatePassword(user.id, hash);
  await userRepository.writeAuditLog({
    userId: user.id,
    actorName: user.fullName,
    actorRole: user.role,
    action: 'Updated account password',
    recordRef: user.username
  });

  return { message: 'Password updated successfully.' };
}

async function keepAlive(user) {
  await userRepository.touchActivity(user.id);
  return { active: true, sessionTimeoutMinutes: config.sessionTimeoutMinutes };
}

module.exports = { login, logout, changePassword, keepAlive };
