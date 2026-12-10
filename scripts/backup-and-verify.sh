#!/usr/bin/env bash

set -euo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

PROJECT_DIR="/home/mustafa/myapay"
cd "$PROJECT_DIR"

BACKUP_DIR="backups/postgres"
LOG_DIR="logs"
LOG_FILE="$LOG_DIR/backup.log"
TIMESTAMP=$(date +"%Y%m%d-%H%M%S")
BACKUP_FILE="$BACKUP_DIR/myapay-$TIMESTAMP.sql"

mkdir -p "$BACKUP_DIR"
mkdir -p "$LOG_DIR"

{
    echo "========================================"
    echo "Backup job started: $(date)"
    echo "Creating PostgreSQL backup..."

    docker exec myapay-db \
        pg_dump -U myapay -d myapay \
        > "$BACKUP_FILE"

    echo "Backup created: $BACKUP_FILE"

    echo "Verifying backup..."

    ./scripts/verify-postgres-backup.sh "$BACKUP_FILE"

    echo "Backup and verification completed successfully."

    echo "Running backup retention cleanup..."
    ./scripts/cleanup-old-backups.sh

    date +%s > runtime/last_successful_backup.timestamp
    echo "Recorded successful backup timestamp."

    echo "Backup job finished: $(date)"
} 2>&1 | tee -a "$LOG_FILE"
