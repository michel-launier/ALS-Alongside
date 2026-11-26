#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
COMPOSE_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$COMPOSE_DIR/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

cd "$COMPOSE_DIR"

if [ ! -f .env ]; then
  echo "ERROR: .env not found. Run from docker-compose directory."
  exit 1
fi
source .env

echo "Starting backups — $TIMESTAMP"

# ---- PostgreSQL -----------------------------------------------
echo "  Backing up PostgreSQL..."
mkdir -p "$BACKUP_DIR/postgres"
docker compose exec -T postgres \
  pg_dump -U "$POSTGRES_USER" alongside \
  | gzip > "$BACKUP_DIR/postgres/alongside_${TIMESTAMP}.sql.gz"
echo "  Saved: backups/postgres/alongside_${TIMESTAMP}.sql.gz"

# ---- OpenSearch (index templates & settings snapshot) ---------
echo "  Backing up OpenSearch configuration..."
mkdir -p "$BACKUP_DIR/opensearch"
curl -sf "http://localhost:${OPENSEARCH_PORT}/_index_template/audit-log-template" \
  | jq . > "$BACKUP_DIR/opensearch/index-template_${TIMESTAMP}.json"
echo "  Saved: backups/opensearch/index-template_${TIMESTAMP}.json"

# ---- Retention: keep last 30 days ----------------------------
find "$BACKUP_DIR" -type f -mtime +30 -delete

echo "Backups complete."
