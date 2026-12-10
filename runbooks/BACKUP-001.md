# BACKUP-001 - myaPay PostgreSQL Backup Operations

Customer: myaPay
Service: PostgreSQL

## Backup Command

Run:

./scripts/backup-and-verify.sh

## What the job does

1. Creates a timestamped PostgreSQL backup .
2. Stores it in:

backups/postgres/

3. Restores the backup into a temporary verification database .
4. Checks that customer data is present .
5. Deletes the temporary verification database .
6. Logs the full operation to:

logs/backup.log

## Backup Retention

Backups older than 7 days are removed using:

./scripts/cleanup-old-backups.sh

## Manual Restore

To restore a backup:

docker exec -i myapay-db psql -U myapay -d myapay < backups/postgres/<backup-file>.sql

## Verification

After restore:

docker exec myapay-db psql -U myapay -d myapay -c "SELECT COUNT(*) FROM customers;"

## Status

Operational

## Backup Monitoring

The API exposes the Prometheus metric:

myapay_backup_last_success_timestamp_seconds

Backup age is calculated with:

(time() - myapay_backup_last_success_timestamp_seconds) / 3600

Grafana displays this on the:

myaPay Operations

dashboard in the:

myaPay Backup Age

panel .

## Stale Backup Alert

Alert name:

myaPayBackupStale

A backup is considered stale when no successfully verified PostgreSQL backup has been recorded for more than 26 hours .

Prometheus condition:

time() - myapay_backup_last_success_timestamp_seconds > 93600

Alert hold period:

15 minutes

Severity:

critical
