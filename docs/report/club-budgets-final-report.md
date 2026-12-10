# CSS4003 · Final Project Report
## Club Budgets — My Service in Production

| Field | Value |
| --- | --- |
| Student | Inria Kalalo |
| Repository | [Club Budgets on GitHub](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform) |
| Final commit / tag | [`final` tag](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/tree/final). The recorded demo shows `5d027294c775` running in the lab. |
| Track | AWS Academy Learner Lab, `us-east-1` |
| Demo video | [Club Budgets complete live demo (4:53)](https://drive.google.com/file/d/1J9WXhu4tzuPe_2K3Rsmw2Jt3Q92i_Rue/view) |
| Live URL | [Observed lab endpoint](http://54.167.13.136/) at verification time. Learner Lab public IPs can change. |

## 0. My variant

| Field | My value | Where it is applied |
| --- | --- | --- |
| theme | Club Budgets | [Application config](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/app.yaml) |
| resource_prefix | dv-kalalo-inriaaltje-5353 | [Terraform](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/terraform/aws/main.tf) |
| vpc_cidr | 10.190.0.0/16 | [Network](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/terraform/aws/network.tf) |
| db_engine | PostgreSQL, self-hosted | [StatefulSet](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/postgres.yaml) |
| clickhouse_required | yes | [ClickHouse](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/clickhouse.yaml) |
| cluster | k3s-2-nodes | [EC2 bootstrap](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/terraform/aws/compute.tf) |
| logging_stack | cloud-logging-fluentbit | [Fluent Bit](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/observability/logging.yaml) |
| password_min_length | 12 | [Password initialization](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/postgres-init.sh) |
| password_require_symbol | yes | [CI checks](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/.github/workflows/ci.yml) |
| hpa_cpu_target | 70% | [Application HPA](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/app.yaml) |
| alert_error_rate_pct | 4% | [Alert rules](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/observability/alerts.yml) |
| alert_p95_ms | 300 ms | [Alert rules](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/observability/alerts.yml) |
| backup_cron_utc | 44 2 * * * | [Backup CronJob](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/backup.yaml) |
| backup_retention_days | 14 | [S3 lifecycle](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/terraform/aws/services.tf) |

<!-- page -->
## 1. Architecture

<!-- architecture -->

The public EC2 server receives HTTP through Traefik, which routes to FastAPI pods on the two-node k3s cluster. PostgreSQL and ClickHouse are internal StatefulSets with persistent volumes. The server fetches credentials from Secrets Manager and applies Kubernetes Secrets, while GitHub Actions publishes images to ECR and invokes deployment via SSM. Prometheus scrapes application, node and database metrics, Grafana presents those metrics, and Fluent Bit sends container logs to CloudWatch. The S3 bucket stores PostgreSQL dumps, while application attachments use pod-local storage.

## 2. Linux operations

The [backup](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/ops/backup.sh), [restore](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/ops/restore.sh) and [health check](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/ops/healthcheck.sh) scripts provide the operational entry points. The [EC2 user-data bootstrap](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/terraform/aws/bootstrap/k3s.sh.tftpl) installs and joins k3s. The [CronJob](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/backup.yaml) schedules backups at 02:44 UTC. The recorded manual Job `backup-test-170116` uploaded a dump to S3 on 10 December 2026 at approximately 17:01 UTC. A separate scheduled-run receipt was not captured.

## 3. Git workflow

Main required the `test` check. Twelve merged PRs were verified through #18, including #17 for submission documentation and #18 for deployed build metadata. Commits use Conventional Commit prefixes. See [merged pull requests](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/pulls?q=is%3Apr+is%3Amerged), [v0.1.0](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/releases/tag/v0.1.0), [v0.1.1](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/releases/tag/v0.1.1) and [the changelog](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/main/CHANGELOG.md). The [v0.1.2 release page](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/releases/tag/v0.1.2) tracks the final release workflow. A branch-protection export and a standalone full-history scan receipt remain pending. The [CI workflow](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/.github/workflows/ci.yml) configures full checkout and gitleaks.

<!-- page -->
## 4. Cloud & network

| Path | Source | Port | Purpose |
| --- | --- | --- | --- |
| Public ingress | Internet | TCP 80 | HTTP to Traefik on the k3s server |
| Cluster API | Cluster security group | TCP 6443 | k3s control-plane access |
| Flannel | Cluster security group | UDP 8472 | Node overlay |
| Kubelet | Cluster security group | TCP 10250 | Node management |
| Outbound HTTPS | Cluster nodes | TCP 443 | AWS APIs, packages and registries |

The VPC uses public `10.190.1.0/24` and private `10.190.2.0/24` subnets. The private node routes outbound through NAT. A laptop TCP test succeeded on public port 80 and failed on port 5432 on the same server address. The EC2 console showed `LabRole` attached, and [compute configuration](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/terraform/aws/compute.tf) uses an instance profile. A separate on-node identity receipt was not captured. See [Terraform network rules](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/terraform/aws/network.tf).

<!-- evidence network -->

## 5. Docker & registry

The [Dockerfile](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/Dockerfile) builds a virtual environment in a separate stage and runs Uvicorn as the non-root `app` user, UID 10001. The [Compose configuration](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/compose.yaml) supports local runs. The [main deploy](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48627284554) uses a Git SHA, while the [tag workflow](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48617788757) deploys and releases `v0.1.1`. Final image size, runtime `id` output, a direct ECR tag listing and a fresh local Compose run were not captured for this report.

<!-- page -->
## 6. Orchestration (cluster)

The [manifests](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s) define FastAPI Deployment, ClusterIP Service, Traefik Ingress, liveness on `/healthz`, readiness on `/readyz`, resources, ConfigMap, Secrets and HPA. PostgreSQL and ClickHouse use StatefulSets and PVCs. The HPA has a CPU target of 70% and a range of two to four replicas. A 90-second load test observed a scale-up from two to four replicas and logged 17,941 successful requests with zero failures.

The server was cordoned and drained for application pods only. Two pods were evicted, all four application pods became Ready on the agent and the readiness check succeeded. The server was then uncordoned. This drill established application rescheduling within the cluster. A combined resource inventory and full node-outage drill were not captured.

A rolling restart before the termination hook produced 331 successful requests, three HTTP 502 responses and one timeout with four replicas. PR #16 introduced a ten-second `preStop` pause. After [deploy #8](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48627284554), a two-replica rolling restart used the same image and returned 459 successful requests with zero failures over 120 seconds. Different replica counts limit direct comparison. A separate zero-error image-changing rollout was not captured. The [approved rollback run](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48617067830) succeeded.

<!-- evidence rollout -->

## 7. Database: roles, policy, backups

The self-hosted [PostgreSQL 17.6 StatefulSet](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/postgres.yaml) stores its data on a PVC. The [initialization script](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/postgres-init.sh) gives DDL ownership to `admin`, DML to `app_rw` and SELECT to `app_ro`. Direct logins showed that `app_ro` read two rows and was denied UPDATE, while `app_rw` updated one row and rolled back. The exact INSERT and DROP denial commands requested in the rubric were not captured. Grafana uses Prometheus metrics, and PostgreSQL health is supplied by the exporter.

PostgreSQL uses SCRAM authentication. Initialization and deploy scripts check the 12-character plus symbol policy, and the [CI workflow](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/.github/workflows/ci.yml) checks weak and strong examples. The [app endpoint](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/app/main.py) exposes the policy check. The lab archive was uploaded to the private S3 backup bucket and restored into an initially empty separate database, where item IDs 1 and 2 were recovered. A ClickHouse query returned a `create` event for item 2 after the [analytics fix](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/pull/8).

<!-- page -->
## 8. Secret management

The server reads the Secrets Manager value through its instance role, validates it, and applies separate application and database Secrets via the [deploy script](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/k8s/deploy.sh). The `app_ro` password was rotated. The old password failed authentication, the new password read two rows, and both AWS Secrets Manager and the Kubernetes Secret were updated. Application readiness still reported `ready`, `db` and `storage` as true. The app connects as `app_rw`, so this test validates reader rotation and continued app health. It does not establish app-writer password rotation. A standalone image-history audit remains pending.

## 9. Security checks (CI gates)

| Gate | Tool | Workflow | Blocking |
| --- | --- | --- | --- |
| Secrets | gitleaks | CI | Yes |
| Image | Trivy HIGH/CRITICAL | CI | Yes, scoped exceptions |
| Dependencies | pip-audit | CI | Yes |
| IaC | Trivy config | CI | Yes, scoped exceptions |
| Password policy | Weak and strong example checks | CI | Yes |

See the [CI workflow](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/.github/workflows/ci.yml) and [blocked PR #3 run](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48516824504/job/149048976939?pr=3). The fix added scoped exceptions for eleven unfixed Debian findings with a 17 December expiry. IaC exceptions document HTTPS egress, S3 encryption control interpretation and read-only exporter host mounts. Review those exceptions before reusing the configuration.

## 10. Monitoring

Prometheus reported both application endpoints `up=1`. Earlier target checks also showed node and database exporter targets up. The [Grafana dashboard JSON](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/observability/club-budgets.json) provisions ten panels including request rate, 5xx, p95 latency, node CPU and memory, app replica health, and database health. The [alert rules](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/observability/alerts.yml) include 5xx over 4%, p95 over 300 ms, and PostgreSQL exporter availability. Temporarily scaling down the exporter produced `ClubBudgetsPostgresDown: firing`, and its replica was subsequently restored.

The Grafana API returned the dashboard and panel titles. The [live video](https://drive.google.com/file/d/1J9WXhu4tzuPe_2K3Rsmw2Jt3Q92i_Rue/view) shows the time picker and charts starting at 2:07. A later Session Manager connection loaded the dashboard in the browser and displayed request rate, p95 latency, node metrics and database health. The 5xx panel displayed No data for the selected window. The evidence appendix includes the dashboard capture.

<!-- page -->
## 11. Logging

Fluent Bit sends pod logs to the CloudWatch group `dv-kalalo-inriaaltje-5353-pods` with seven-day retention. This covers short lab investigations while bounding storage. Filtering on request ID `club-budgets-demo-172536` returned the structured GET `/api/items` log with status 200 and duration 7 ms. See [logging manifests](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/observability/logging.yaml) and [log group configuration](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/terraform/aws/services.tf).

## 12. CI/CD

The [CI workflow](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/.github/workflows/ci.yml) runs on PRs and main. [CI #24](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48624408640) checked the PR #16 merge revision. [AWS deployment #8](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48627284554) deployed that SHA after CI. [Release #6](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48617788757) deployed `v0.1.1` after GitHub Environment approval. [Run #5](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/actions/runs/48617067830) demonstrates the manual rollback route. For a rollback, select a compatible published image SHA in the deployment workflow and approve the production job.

The GitHub-hosted runner uses short-lived Learner Lab credentials. SSM applies manifests on the server using its attached instance role. Expired session credentials caused an ECR denial in run #7. After replacing the three credentials and rerunning main CI, run #8 succeeded. The environments use one lab cluster.

## 13. Infrastructure as code

[Terraform](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/blob/b2a897e/terraform/aws) provisions the VPC, subnets, NAT, EC2 instances with bootstrap, security groups, ECR, S3 lifecycle and secret placeholder. Local state stays outside Git, and secret values are populated separately. The initial S3 provider refresh received an explicit denial for `GetObjectLockConfiguration`. The existing bucket was recovered in state and the final settings were applied with refresh disabled. A clean normal post-apply plan and destroy/reapply proof remain outstanding.

<!-- page -->
## 14. Decisions (ADRs)

| ADR | Decision | Alternatives and reason |
| --- | --- | --- |
| 0001 | Two k3s EC2 nodes | Single-node k3s cannot demonstrate cross-node rescheduling. Managed Kubernetes adds cost. |
| 0002 | Fluent Bit to CloudWatch | Local logs expire with pods. Loki adds infrastructure and differs from the variant. |
| 0003 | Deploy-time secret sync | Manual copies drift. An operator adds infrastructure and IAM integration. |
| 0004 | Scheduled S3 logical dumps | Snapshots are less convenient for SQL restore checks. WAL archiving adds complexity. |

See the [architecture decision records](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/tree/main/docs/adr).

## 15. Cost and teardown

The always-on baseline in N. Virginia is **USD 165.62 per 730-hour month**, before Learner Lab credits and usage charges. It covers two t3.large instances, two 25 GB gp3 volumes, one NAT gateway and two public IPv4 addresses. Storage, logging, registry, secret fees and transfer remain usage-dependent. See [AWS Pricing Calculator](https://calculator.aws/), [EC2 pricing](https://aws.amazon.com/ec2/pricing/on-demand/) and [VPC pricing](https://aws.amazon.com/vpc/pricing/). A saved Calculator share link and teardown evidence are pending. No teardown was performed for this report.

## 16. Reflection

The hardest problems were distinguishing a ready Kubernetes rollout from ingress availability and recovering from short-lived Learner Lab credentials. Bounded ingress health retries and a termination hook addressed different phases of the deployment. Re-running a diagnostic probe verified the effect without hiding failed requests. Next I would add a version-changing traffic test, move attachment storage off individual pods, and complete the recorded rebuild and dashboard capture.
