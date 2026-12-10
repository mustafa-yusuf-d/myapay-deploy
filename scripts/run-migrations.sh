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

COMPOSE=(
  docker-compose
  --env-file .env
  --env-file "environments/${ENVIRONMENT}/deploy.env"
  -p "myapay-${ENVIRONMENT}"
  -f docker-compose.workload.yml
)

"${COMPOSE[@]}" exec -T db \
  psql -U myapay -d myapay -v ON_ERROR_STOP=1 \
  -c "CREATE TABLE IF NOT EXISTS schema_migrations (
        version TEXT PRIMARY KEY,
        applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      );"

for migration in migrations/*.sql; do
  version="$(basename "$migration")"

  applied="$(
    "${COMPOSE[@]}" exec -T db \
      psql -U myapay -d myapay -tAc \
      "SELECT 1 FROM schema_migrations WHERE version = '${version}';"
  )"

  if [ "$applied" = "1" ]; then
    echo "SKIP  $version"
    continue
  fi

  echo "APPLY $version"

  {
    echo "BEGIN;"
    cat "$migration"
    echo
    echo "INSERT INTO schema_migrations (version) VALUES ('${version}');"
    echo "COMMIT;"
  } | "${COMPOSE[@]}" exec -T db \
        psql -U myapay -d myapay -v ON_ERROR_STOP=1
done
