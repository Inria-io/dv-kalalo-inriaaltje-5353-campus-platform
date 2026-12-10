#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || ! $1 =~ ^s3://dv-kalalo-inriaaltje-5353-backup-[0-9]{12}/postgres/[A-Za-z0-9._-]+\.dump$ ]]; then
  echo "Usage: bash ops/restore.sh S3_BACKUP_URI" >&2
  exit 2
fi

namespace=dv-kalalo-inriaaltje-5353
archive=$(mktemp)
trap 'rm -f "$archive"' EXIT
aws s3 cp "$1" "$archive" --region us-east-1 --only-show-errors
test -s "$archive"

# A new database is created for each drill. Never restore into campus.
database="restore_$(date -u +%Y%m%d_%H%M%S)_$$"
kubectl() {
  sudo k3s kubectl -n "$namespace" "$@"
}
pod="$namespace-postgres-0"
kubectl exec "$pod" -- createdb -U postgres "$database"
printf 'Before restore (items table should be absent):\n'
kubectl exec "$pod" -- psql -U postgres -d "$database" -v ON_ERROR_STOP=1 \
  -c "SELECT to_regclass('public.items') AS items_table;"
kubectl exec -i "$pod" -- pg_restore -U postgres -d "$database" \
  --exit-on-error --single-transaction --no-owner --no-privileges <"$archive"
printf 'After restore:\n'
kubectl exec "$pod" -- psql -U postgres -d "$database" -v ON_ERROR_STOP=1 \
  -c 'SELECT id, title FROM public.items ORDER BY id LIMIT 20;'
printf 'Restored database: %s\n' "$database"
