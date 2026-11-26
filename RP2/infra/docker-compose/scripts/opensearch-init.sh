#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
COMPOSE_DIR="$(dirname "$SCRIPT_DIR")"

cd "$COMPOSE_DIR"
source .env

OPENSEARCH_URL="http://localhost:${OPENSEARCH_PORT}"

echo "Waiting for OpenSearch to be ready..."
until curl -sf "${OPENSEARCH_URL}/_cluster/health" > /dev/null; do
  sleep 2
done
echo "OpenSearch is ready."

echo "Creating audit log index template..."
curl -sf -X PUT "${OPENSEARCH_URL}/_index_template/audit-log-template" \
  -H "Content-Type: application/json" \
  -d '{
    "index_patterns": ["alongside-log-*"],
    "template": {
      "settings": {
        "number_of_shards":   1,
        "number_of_replicas": 0,
        "index.lifecycle.name":             "audit-log-policy",
        "index.lifecycle.rollover_alias":   "alongside-log"
      },
      "mappings": {
        "properties": {
          "timestamp":   { "type": "date"    },
          "cluster":     { "type": "keyword" },
          "environment": { "type": "keyword" },
          "log":         { "type": "text"    }
        }
      }
    }
  }'

echo ""
echo "Creating Kafka topics..."
docker compose exec -T kafka \
  kafka-topics.sh \
    --bootstrap-server localhost:9092 \
    --create \
    --topic audit-log \
    --partitions 1 \
    --replication-factor 1 \
    --if-not-exists

echo ""
echo "Initialization complete."
echo "  OpenSearch index template: alongside-log-*"
echo "  Kafka topic:               audit-log"
