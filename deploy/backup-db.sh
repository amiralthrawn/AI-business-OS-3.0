#!/bin/sh
# Daily PostgreSQL dump, kept 14 days. Run from cron on the VPS, e.g.:
#   0 3 * * * /opt/aibos/backup-db.sh
# Copy /opt/aibos/backups off the server too (see HOSTINGER.md).
set -eu
DIR=${BACKUP_DIR:-/opt/aibos/backups}
mkdir -p "$DIR"
CONTAINER=$(docker ps --filter "name=db" --filter "ancestor=postgres:16" --format '{{.Names}}' | head -n1)
docker exec "$CONTAINER" pg_dump -U aibos3 aibos3 | gzip > "$DIR/aibos3-$(date +%F).sql.gz"
find "$DIR" -name 'aibos3-*.sql.gz' -mtime +14 -delete
