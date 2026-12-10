#!/usr/bin/env bash
set -euo pipefail

ENVIRONMENT="${1:-}"

case "$ENVIRONMENT" in
  dev|int|qa|preprod|prod)
    ;;
  *)
    echo "Usage: $0 {dev|int|qa|preprod|prod}"
    exit 1
    ;;
esac

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

set -a
source .env
source "environments/${ENVIRONMENT}/deploy.env"
set +a

COMPOSE=(
  docker-compose
  --env-file .env
  --env-file "environments/${ENVIRONMENT}/deploy.env"
  -p "myapay-${ENVIRONMENT}"
  -f docker-compose.workload.yml
)

echo "Starting myaPay ${ENVIRONMENT}..."
"${COMPOSE[@]}" up -d --build

echo "Waiting for PostgreSQL..."
for attempt in $(seq 1 30); do
  if "${COMPOSE[@]}" exec -T db \
      pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" >/dev/null 2>&1; then
    break
  fi

  if [ "$attempt" -eq 30 ]; then
    echo "ERROR: PostgreSQL did not become ready."
    exit 1
  fi

  sleep 2
done

echo "Running database migrations..."
./scripts/run-migrations.sh "$ENVIRONMENT"

echo "Waiting for application health..."
for attempt in $(seq 1 30); do
  if curl -fsS "http://127.0.0.1:${WEB_PORT}/api/health" >/dev/null; then
    break
  fi

  if [ "$attempt" -eq 30 ]; then
    echo "ERROR: Application did not become healthy."
    exit 1
  fi

  sleep 2
done

echo "Running database smoke test..."
curl -fsS "http://127.0.0.1:${WEB_PORT}/api/db-health"

echo
echo "DEPLOYMENT SUCCESSFUL: myaPay ${ENVIRONMENT}"
