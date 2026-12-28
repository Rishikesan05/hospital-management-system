# SLTCARE HMS — Automated PostgreSQL Backup Script (Linux / macOS / CI)
# Usage:
#   DATABASE_URL="postgres://..." ./backup.sh daily
#   DATABASE_URL="postgres://..." ./backup.sh weekly
#
# Cron schedule (PDF Section 10):
#   0 2 * * *  DATABASE_URL="..." /opt/sltcare/server/scripts/backup.sh daily
#   0 3 * * 0  DATABASE_URL="..." /opt/sltcare/server/scripts/backup.sh weekly

set -euo pipefail

MODE="${1:-daily}"
BACKUP_DIR="${BACKUP_DIR:-./backups}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
FILENAME="sltcare_${MODE}_${TIMESTAMP}.sql.gz"

if [ -z "${DATABASE_URL:-}" ]; then
  echo "ERROR: DATABASE_URL is required." >&2
  exit 1
fi

mkdir -p "$BACKUP_DIR"

echo "[$(date -Iseconds)] Starting $MODE backup -> $BACKUP_DIR/$FILENAME"
pg_dump --no-owner --no-acl --clean --if-exists "$DATABASE_URL" | gzip > "$BACKUP_DIR/$FILENAME"

# Retain last 7 daily backups and last 4 weekly full backups
if [ "$MODE" = "daily" ]; then
  ls -1t "$BACKUP_DIR"/sltcare_daily_*.sql.gz 2>/dev/null | tail -n +8 | xargs -r rm --
elif [ "$MODE" = "weekly" ]; then
  ls -1t "$BACKUP_DIR"/sltcare_weekly_*.sql.gz 2>/dev/null | tail -n +5 | xargs -r rm --
fi

echo "[$(date -Iseconds)] Backup completed successfully: $BACKUP_DIR/$FILENAME"
