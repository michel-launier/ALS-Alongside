#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
COMPOSE_DIR="$(dirname "$SCRIPT_DIR")"

echo "=========================================="
echo " Alongside Infrastructure — Docker Compose"
echo "=========================================="
echo ""

cd "$COMPOSE_DIR"

# ---- Pre-flight checks ----------------------------------------

if [ ! -f .env ]; then
  echo "ERROR: .env not found."
  echo "  cp .env.example .env  then fill in real passwords."
  exit 1
fi

# Load env to read SERVER_HOST
source .env
SERVER_HOST="${SERVER_HOST:-localhost}"

# ---- TLS certificate ------------------------------------------
# Regenerate if missing OR if the cert's CN doesn't match SERVER_HOST.
CERT_CN=$(openssl x509 -noout -subject -in configs/certs/cert.pem 2>/dev/null \
  | sed -n 's/.*CN\s*=\s*//p' | tr -d ' ' || echo "")

if [ ! -f configs/certs/cert.pem ] || [ ! -f configs/certs/key.pem ] || [ "$CERT_CN" != "$SERVER_HOST" ]; then
  echo "Generating TLS certificate for: $SERVER_HOST"
  mkdir -p configs/certs

  # Build SAN extension — include both IP and DNS entries so browsers accept it.
  SAN="DNS:${SERVER_HOST}"
  # If SERVER_HOST looks like an IP address, add an IP SAN as well.
  if [[ "$SERVER_HOST" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    SAN="IP:${SERVER_HOST},DNS:${SERVER_HOST}"
  fi

  openssl req -x509 -newkey rsa:4096 \
    -keyout configs/certs/key.pem \
    -out    configs/certs/cert.pem \
    -days   365 -nodes \
    -subj   "/C=CA/O=Alongside/CN=${SERVER_HOST}" \
    -addext "subjectAltName=${SAN}"

  chmod 644 configs/certs/cert.pem
  chmod 600 configs/certs/key.pem
  echo "  Certificate generated: configs/certs/cert.pem (SAN=${SAN})"
fi

# ---- Create local data & backup directories -------------------
mkdir -p backups/postgres backups/opensearch
mkdir -p data/postgres data/opensearch data/kafka data/zookeeper data/valkey data/grafana

# ---- Start services -------------------------------------------
echo "Starting services..."
docker compose up -d

echo ""
echo "Waiting for services to become healthy (up to 120s)..."
timeout=120
elapsed=0
while [ $elapsed -lt $timeout ]; do
  unhealthy=$(docker compose ps --format json 2>/dev/null \
    | grep -c '"Health":"unhealthy"' || true)
  starting=$(docker compose ps --format json 2>/dev/null \
    | grep -c '"Health":"starting"' || true)
  if [ "$unhealthy" -eq 0 ] && [ "$starting" -eq 0 ]; then
    break
  fi
  sleep 5
  elapsed=$((elapsed + 5))
done

# ---- Status report --------------------------------------------
echo ""
echo "Service Status:"
docker compose ps

echo ""
echo "Health checks:"

echo -n "  PostgreSQL:           "
docker compose exec -T postgres pg_isready -U "$POSTGRES_USER" \
  && echo "healthy" || echo "UNHEALTHY"

echo -n "  OpenSearch:           "
curl -sf "http://localhost:${OPENSEARCH_PORT}/_cluster/health" \
  | grep -q '"status":"green"\|"status":"yellow"' \
  && echo "healthy" || echo "UNHEALTHY"

echo -n "  Valkey:               "
docker compose exec -T valkey valkey-cli ping \
  | grep -q "PONG" && echo "healthy" || echo "UNHEALTHY"

echo -n "  Keycloak:             "
curl -sf "http://localhost:${KEYCLOAK_PORT}/auth/health/ready" \
  | grep -q "UP" && echo "healthy" || echo "UNHEALTHY"

echo -n "  Hello World (HTTPS):  "
curl -skf "https://${SERVER_HOST}/health" \
  | grep -q '"status":"ok"' && echo "healthy" || echo "UNHEALTHY"

echo ""
echo "=========================================="
echo " Services available at https://${SERVER_HOST}/"
echo ""
echo "   API:                  https://${SERVER_HOST}/api/"
echo "   API Docs (Swagger):   https://${SERVER_HOST}/api-docs/"
echo "   Keycloak:             https://${SERVER_HOST}/auth/"
echo "   Grafana:              https://${SERVER_HOST}/grafana/"
echo "   OpenSearch Dashboards:https://${SERVER_HOST}/dashboards/"
echo "   MinIO Console:        http://${SERVER_HOST}:${MINIO_CONSOLE_PORT}/"
echo "   Prometheus:           http://${SERVER_HOST}:${PROMETHEUS_PORT}/"
echo ""
echo " Useful commands:"
echo "   docker compose logs -f            (all logs)"
echo "   docker compose logs -f hello-world"
echo "   docker compose down               (stop)"
echo "   docker compose down -v            (stop + delete volumes)"
echo "=========================================="
