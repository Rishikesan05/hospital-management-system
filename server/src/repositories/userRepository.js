const db = require('../config/db');

async function findUserByUsername(username) {
  const { rows } = await db.query(
    `SELECT u.*, r.name AS role_name, r.permissions
     FROM users u
     JOIN roles r ON r.id = u.role_id
     WHERE LOWER(u.username) = LOWER($1)`,
    [username]
  );
  return rows[0] || null;
}

async function findUserById(id) {
  const { rows } = await db.query(
    `SELECT u.*, r.name AS role_name, r.permissions
     FROM users u
     JOIN roles r ON r.id = u.role_id
     WHERE u.id = $1`,
    [id]
  );
  return rows[0] || null;
}

async function recordLogin(userId) {
  await db.query(
    `UPDATE users SET last_login_at = NOW(), last_activity_at = NOW() WHERE id = $1`,
    [userId]
  );
}

async function touchActivity(userId) {
  await db.query(`UPDATE users SET last_activity_at = NOW() WHERE id = $1`, [userId]);
}

async function clearActivity(userId) {
  await db.query(`UPDATE users SET last_activity_at = NULL WHERE id = $1`, [userId]);
}

async function updatePassword(userId, passwordHash) {
  await db.query(
    `UPDATE users SET password_hash = $1, password_changed_at = NOW() WHERE id = $2`,
    [passwordHash, userId]
  );
}

async function listRoles() {
  const { rows } = await db.query(`SELECT id, name, description, permissions FROM roles ORDER BY id ASC`);
  return rows;
}

async function updateRolePermissions(roleId, permissions) {
  const { rows } = await db.query(
    `UPDATE roles SET permissions = $1::jsonb WHERE id = $2 RETURNING id, name, description, permissions`,
    [JSON.stringify(permissions), roleId]
  );
  return rows[0] || null;
}

async function writeAuditLog({ userId, actorName, actorRole, action, recordRef = null, status = 'Recorded' }) {
  const { rows } = await db.query(
    `INSERT INTO audit_logs (user_id, actor_name, actor_role, action, record_ref, status)
     VALUES ($1, $2, $3, $4, $5, $6)
     RETURNING *`,
    [userId || null, actorName, actorRole, action, recordRef, status]
  );
  return rows[0];
}

async function listAuditLogs(limit = 30) {
  const { rows } = await db.query(
    `SELECT id, actor_name, actor_role, action, record_ref, status, created_at
     FROM audit_logs
     ORDER BY created_at DESC
     LIMIT $1`,
    [limit]
  );
  return rows;
}

async function listBackupLogs(limit = 10) {
  const { rows } = await db.query(
    `SELECT id, backup_type, snapshot_ref, status, created_at
     FROM backup_logs
     ORDER BY created_at DESC
     LIMIT $1`,
    [limit]
  );
  return rows;
}

async function createBackupLog(backupType, snapshotRef) {
  const { rows } = await db.query(
    `INSERT INTO backup_logs (backup_type, snapshot_ref, status)
     VALUES ($1, $2, 'Verified')
     RETURNING *`,
    [backupType, snapshotRef]
  );
  return rows[0];
}

module.exports = {
  findUserByUsername,
  findUserById,
  recordLogin,
  touchActivity,
  clearActivity,
  updatePassword,
  listRoles,
  updateRolePermissions,
  writeAuditLog,
  listAuditLogs,
  listBackupLogs,
  createBackupLog
};
