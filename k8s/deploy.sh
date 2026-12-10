#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 || ! $1 =~ ^[0-9]{12}\.dkr\.ecr\.us-east-1\.amazonaws\.com$ || ! $2 =~ ^[0-9a-f]{40}$ ]]; then
  echo "Usage: bash k8s/deploy.sh ECR_REGISTRY FULL_GIT_SHA" >&2
  exit 2
fi

registry=$1
sha=$2
prefix=dv-kalalo-inriaaltje-5353
manifest_dir=$(cd -- "$(dirname -- "$0")" && pwd)

kubectl() {
  sudo k3s kubectl "$@"
}

kubectl apply -f "$manifest_dir/namespace.yaml"

aws --region us-east-1 secretsmanager get-secret-value \
  --secret-id "$prefix-app" --query SecretString --output text |
  python3 -c '
import base64
import json
import string
import sys
from urllib.parse import quote

prefix = sys.argv[1]
values = json.load(sys.stdin)
passwords = ("POSTGRES_PASSWORD", "ADMIN_PASSWORD", "DB_PASSWORD", "READONLY_PASSWORD", "CLICKHOUSE_PASSWORD")
for key in passwords:
    value = values.get(key)
    if not isinstance(value, str) or len(value) < 12 or not any(c in string.punctuation for c in value):
        sys.exit(f"Password policy failed for {key}")
if not isinstance(values.get("SECRET_KEY"), str) or len(values["SECRET_KEY"]) < 32:
    sys.exit("SECRET_KEY must have at least 32 characters")

clickhouse_password = quote(values["CLICKHOUSE_PASSWORD"], safe="")
app = {
    "SECRET_KEY": values["SECRET_KEY"],
    "DB_PASSWORD": values["DB_PASSWORD"],
    "CLICKHOUSE_URL": f"clickhouse://analytics:{clickhouse_password}@{prefix}-clickhouse:8123/campus",
}
db = {key: values[key] for key in passwords if key != "DB_PASSWORD"}

def obj(suffix, data):
    return {
        "apiVersion": "v1",
        "kind": "Secret",
        "metadata": {"name": f"{prefix}-{suffix}"},
        "type": "Opaque",
        "data": {key: base64.b64encode(value.encode()).decode() for key, value in data.items()},
    }

print(json.dumps({"apiVersion": "v1", "kind": "List", "items": [obj("app-secrets", app), obj("db-secrets", db)]}))
' "$prefix" | kubectl -n "$prefix" apply --server-side -f -

aws --region us-east-1 ecr get-login-password |
  python3 -c '
import base64
import json
import sys

registry, name = sys.argv[1:]
password = sys.stdin.read().strip()
if not password:
    sys.exit("ECR login returned no token")
auth = base64.b64encode(f"AWS:{password}".encode()).decode()
config = json.dumps({"auths": {registry: {"auth": auth}}})
print(json.dumps({
    "apiVersion": "v1",
    "kind": "Secret",
    "metadata": {"name": name},
    "type": "kubernetes.io/dockerconfigjson",
    "data": {".dockerconfigjson": base64.b64encode(config.encode()).decode()},
}))
' "$registry" "$prefix-ecr" | kubectl -n "$prefix" apply --server-side -f -

kubectl apply -k "$manifest_dir" -l 'app.kubernetes.io/part-of!=club-budgets-app'
kubectl -n "$prefix" rollout status "statefulset/$prefix-postgres" --timeout=5m
kubectl -n "$prefix" rollout status "statefulset/$prefix-clickhouse" --timeout=5m

kubectl kustomize "$manifest_dir" |
  sed -e "s|club-budgets:configure-ecr-before-deploy|$registry/$prefix-app:$sha|g" \
      -e "s|configure-app-version-before-deploy|${sha:0:12}|g" \
      -e "s|configure-git-sha-before-deploy|$sha|g" |
  kubectl apply -l 'app.kubernetes.io/part-of=club-budgets-app' -f -
kubectl -n "$prefix" rollout status "deployment/$prefix-app" --timeout=5m
