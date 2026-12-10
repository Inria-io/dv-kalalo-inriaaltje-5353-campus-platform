# Club Budgets

Club Budgets is a FastAPI service for managing club budget items, attachments and analytics events. This CSS4003 project operates the service on a two-node k3s cluster in AWS Academy Learner Lab, N. Virginia.

## Architecture

```mermaid
flowchart LR
  User[Internet client] -->|HTTP 80| Ingress
  subgraph VPC["AWS VPC 10.190.0.0/16"]
    subgraph Public["Public subnet 10.190.1.0/24"]
      Ingress["k3s server / Traefik"]
      NAT[NAT gateway]
    end
    subgraph Private["Private subnet 10.190.2.0/24"]
      Agent[k3s agent]
    end
    Ingress --> App["ClusterIP service / FastAPI pods"]
    App --> PG["PostgreSQL / PVC"]
    App --> CH["ClickHouse / PVC"]
    App --> Files["Pod-local attachment volume"]
    Agent --> NAT
    Prom[Prometheus] --> App
    Prom --> PGExporter[PostgreSQL exporter]
    Grafana --> Prom
    Fluent[Fluent Bit] --> CW[CloudWatch Logs]
  end
  Actions[GitHub Actions] --> ECR[ECR]
  Actions --> SSM[Systems Manager]
  SSM --> Ingress
  ECR --> App
  Secrets[Secrets Manager] --> Ingress
  PG -->|Backup CronJob| S3[S3 backup bucket]
```

Only Traefik HTTP is exposed publicly. PostgreSQL and Grafana use internal services. The node instance role provides AWS access, and GitHub Actions uses temporary Learner Lab credentials. Attachment storage is pod-local and unsuitable for durable shared uploads. This lab uses one cluster for both the lab and approval-gated production workflows.

## Run locally

```bash
cp .env.example .env
# Set local credentials in .env and enable CLICKHOUSE_URL if using analytics.
docker compose --profile clickhouse up --build
curl -fsS http://localhost:8000/readyz
make venv && make test && make lint
```

Use `docker compose --profile monitoring up --build` for the local Prometheus and Grafana stack. The API docs are at `http://localhost:8000/docs`. Operational endpoints include `/healthz`, `/readyz`, `/info` and `/metrics`.

## Deploy from zero

1. Start Learner Lab in `us-east-1`. Use the current temporary credentials and follow the [Terraform setup](terraform/aws/README.md) to initialize, plan, and provision the VPC, EC2 nodes, ECR, S3 and secret placeholder.
2. Populate the Secrets Manager placeholder with the keys listed in the [Kubernetes guide](k8s/README.md). Set secret values outside Terraform.
3. Configure GitHub variables, environment credentials and the production approval rule using the [deployment guide](ops/deployment.md).
4. Merge a checked PR to main to trigger a SHA-tagged deploy. Verify both k3s nodes, pod readiness and the public HTTP endpoint. Apply the [observability stack](observability/README.md).
5. Push a version tag from a deployed revision and approve the production deployment. Keep the previous image SHA for rollback.

## Rollback and troubleshooting

Use **Actions → AWS deployment → Run workflow** on main, enter the previous published full image SHA, and approve the production job. Check `/readyz` and confirm the expected image is running. See the [rollback procedure](ops/deployment.md#deploy-release-and-roll-back).

```bash
ns=dv-kalalo-inriaaltje-5353
curl -fsS http://127.0.0.1/readyz
sudo k3s kubectl get nodes -o wide
sudo k3s kubectl -n "$ns" get pods,svc,ingress,hpa,pvc
sudo k3s kubectl -n "$ns" logs "deployment/$ns-app" --tail=100
sudo journalctl -u k3s -n 100 --no-pager
```

For an expired Learner Lab session, refresh all three AWS credential values in the target environment before retrying CI. For backups and restores, use [backup.sh](ops/backup.sh), [restore.sh](ops/restore.sh) and the [scheduled job](k8s/backup.yaml).

## Evidence and documentation

- [Grafana dashboard JSON](observability/club-budgets.json) and [observability runbook](observability/README.md).
- [Security gates](.github/workflows/ci.yml), [deployment workflow](.github/workflows/aws-deployment.yml) and [successful main deployment](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48627284554).
- [Changelog](CHANGELOG.md), [architecture decisions](docs/adr/) and [cost estimate](docs/cost.md).
- [Final project report](docs/report/club-budgets-final-report.pdf) and [submission evidence checklist](docs/submission-verification.md).
- [Watch the complete Club Budgets demo (4:53)](https://drive.google.com/file/d/1J9WXhu4tzuPe_2K3Rsmw2Jt3Q92i_Rue/view). The demo covers the running application, GitHub Actions, Grafana, and CloudWatch. See the [demo and defence guide](docs/demo.md).

## Configuration (environment variables)

Every setting is an environment variable. **Any secret can instead be read from
a file**: set `NAME_FILE=/path/to/file` (this is how Kubernetes and Docker
secrets are mounted).

| Variable | Required | Example / default | Meaning |
|---|---|---|---|
| `SECRET_KEY` | **yes** | 48 random chars | App secret. The app refuses to start if it's missing or shorter than 32 characters. |
| `DB_URL` | **yes** | `postgresql+psycopg://app_rw:${DB_PASSWORD}@db:5432/campus` | Database. Use `mysql+pymysql://...` for MySQL. |
| `DB_PASSWORD` | if `DB_URL` has `${DB_PASSWORD}` | from your secret manager | Filled into `DB_URL` and URL-encoded by the app. |
| `CLICKHOUSE_URL` | no | `clickhouse://analytics:PW@clickhouse:8123/campus` | Enables the ClickHouse events table. |
| `STORAGE_BACKEND` | no | `local` · `s3` · `gcs` | Where attachments go. |
| `BUCKET` | for s3/gcs | `ivanov-230103-files` | Bucket name (or a folder for `local`). |
| `APP_NAME` | no | `campus-app` | Shown on the home page. |
| `APP_OWNER` | no | `Ivanov Ivan (230103001)` | Shown on the home and info endpoints. |
| `APP_VERSION`, `GIT_SHA` | no | set by your CI | Shown on `/info`; useful to prove which release is running. |
| `LOG_LEVEL`, `LOG_FORMAT` | no | `INFO`, `json` | Logging. Keep JSON in production. |
| `PASSWORD_MIN_LENGTH` | no | `12` | Used by the password checker. |

Cloud credentials are **not** configured here. boto3 (AWS) and
google-cloud-storage (GCP) use their default credential chains: an instance
role or service account in the cloud, `AWS_ENDPOINT_URL` for local emulators.
Never put access keys in the image, the repo or `.env` files you commit.

## Endpoints

| Method & path | What it does |
|---|---|
| `GET /` | HTML page with app name, owner, version and the host that served it |
| `GET /info` | JSON: version, git sha, hostname, db engine, storage backend |
| `GET /healthz` | Liveness: the process is up (no dependencies checked) |
| `GET /readyz` | Readiness: database and storage reachable, else **503** |
| `GET /metrics` | Prometheus: `http_requests_total`, `http_request_duration_seconds`, `items_total`, `db_up` |
| `GET/POST /api/items` | List (with `limit`, `offset`) / create items |
| `GET/PUT/DELETE /api/items/{id}` | Read / update / delete one item |
| `POST/GET /api/items/{id}/attachment` | Upload / download a file (multipart field `file`, max 10 MB) |
| `POST /api/admin/check-password` | `{"password": "..."}` → which policy rules pass |

Interactive API docs: `http://localhost:8000/docs`.
