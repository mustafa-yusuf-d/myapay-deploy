#!/usr/bin/env bash

set -e

BACKUP_FILE="$1"
TEST_DB="myapay_backup_verify"

if [ -z "$BACKUP_FILE" ]; then
    echo "Usage: $0 <backup-file>"
    exit 1
fi

if [ ! -f "$BACKUP_FILE" ]; then
    echo "Backup file not found: $BACKUP_FILE"
    exit 1
fi

echo "Creating temporary verification database..."

docker exec myapay-db \
    psql -U myapay -d postgres \
    -c "DROP DATABASE IF EXISTS $TEST_DB WITH (FORCE);"

docker exec myapay-db \
    psql -U myapay -d postgres \
    -c "CREATE DATABASE $TEST_DB OWNER myapay;"

echo "Restoring backup..."

docker exec -i myapay-db \
    psql -U myapay -d "$TEST_DB" \
    < "$BACKUP_FILE" > /dev/null

echo "Checking restored customer count..."

docker exec myapay-db \
    psql -U myapay -d "$TEST_DB" \
    -tAc "SELECT COUNT(*) FROM customers;"

echo "Removing temporary verification database..."

docker exec myapay-db \
    psql -U myapay -d postgres \
    -c "DROP DATABASE $TEST_DB WITH (FORCE);"

echo "Backup verification completed successfully."
