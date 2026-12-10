#!/usr/bin/env bash

set -e

BACKUP_DIR="backups/postgres"
TIMESTAMP=$(date +"%Y%m%d-%H%M%S")
BACKUP_FILE="$BACKUP_DIR/myapay-$TIMESTAMP.sql"

mkdir -p "$BACKUP_DIR"

docker exec myapay-db pg_dump -U myapay -d myapay > "$BACKUP_FILE"

echo "Backup created: $BACKUP_FILE"
