# ADR 0004 — Run scheduled logical backups to S3

## Context
The self-hosted PostgreSQL database needs a backup outside its node-local volume, daily at 02:44 UTC with 14-day retention.

## Decision
Use a Kubernetes CronJob and pg_dump custom-format archives in a private, encrypted S3 bucket. Test restoration with pg_restore in a separate database.

## Alternatives and trade-offs
EBS snapshots are harder to validate as logical restores. Continuous WAL archiving supports point-in-time recovery but increases operational complexity. Daily dumps provide daily recovery points and require a working bucket and role.

[Backup schedule](../../k8s/backup.yaml) · [Restore script](../../ops/restore.sh)
