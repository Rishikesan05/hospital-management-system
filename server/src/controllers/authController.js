const authService = require('../services/authService');

async function login(req, res, next) {
  try {
    const result = await authService.login(req.body);
    res.json(result);
  } catch (err) {
    next(err);
  }
}

async function logout(req, res, next) {
  try {
    const result = await authService.logout(req.user);
    res.json(result);
  } catch (err) {
    next(err);
  }
}

async function me(req, res) {
  res.json({ user: req.user });
}

async function changePassword(req, res, next) {
  try {
    const result = await authService.changePassword(req.user, req.body);
    res.json(result);
  } catch (err) {
    next(err);
  }
}

async function keepAlive(req, res, next) {
  try {
    const result = await authService.keepAlive(req.user);
    res.json(result);
  } catch (err) {
    next(err);
  }
}

module.exports = { login, logout, me, changePassword, keepAlive };
