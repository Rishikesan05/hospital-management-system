function authorize(moduleKey) {
  return (req, res, next) => {
    if (!req.user) {
      return res.status(401).json({ error: 'Authentication required.' });
    }

    if (req.user.role === 'Administrator') {
      return next();
    }

    if (!moduleKey || req.user.permissions[moduleKey] === true) {
      return next();
    }

    return res.status(403).json({
      error: `Access denied. Role "${req.user.role}" does not have permission for "${moduleKey}".`
    });
  };
}

module.exports = { authorize };
