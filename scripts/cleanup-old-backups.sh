#!/usr/bin/env bash

set -e

BACKUP_DIR="backups/postgres"
RETENTION_DAYS=7

echo "Deleting PostgreSQL backups older than $RETENTION_DAYS days..."

find "$BACKUP_DIR" \
  -type f \
  -name 'myapay-*.sql' \
  -mtime +$RETENTION_DAYS \
  -print \
  -delete

echo "Backup cleanup completed."
