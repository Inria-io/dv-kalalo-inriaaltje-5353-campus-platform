#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: backup.sh dump FILE | backup.sh upload FILE" >&2
  exit 2
fi

archive=$2
case "$1" in
  dump)
    : "${PGHOST:?PGHOST is required}" "${PGPASSWORD:?PGPASSWORD is required}"
    pg_dump --format=custom --no-owner --no-privileges --file="$archive"
    pg_restore --list "$archive" >/dev/null
    ;;
  upload)
    test -s "$archive"
    account=$(aws sts get-caller-identity --query Account --output text)
    bucket="dv-kalalo-inriaaltje-5353-backup-$account"
    key="postgres/campus-$(date -u +%Y%m%dT%H%M%SZ)-${HOSTNAME:?HOSTNAME is required}.dump"
    aws s3 cp "$archive" "s3://$bucket/$key" --sse AES256 --only-show-errors
    printf 'Backup uploaded: s3://%s/%s\n' "$bucket" "$key"
    ;;
  *)
    echo "Usage: backup.sh dump FILE | backup.sh upload FILE" >&2
    exit 2
    ;;
esac
