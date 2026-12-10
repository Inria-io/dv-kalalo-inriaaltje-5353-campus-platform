#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || ! $1 =~ ^https?://[^[:space:]]+$ ]]; then
  echo "Usage: bash ops/healthcheck.sh BASE_URL" >&2
  exit 2
fi

base=${1%/}
curl --fail --silent --show-error --max-time 10 "$base/healthz"
printf '\n'
curl --fail --silent --show-error --max-time 10 "$base/readyz"
printf '\n'
