# Demo and defence

[Watch the complete Club Budgets demo (4:53)](https://drive.google.com/file/d/1J9WXhu4tzuPe_2K3Rsmw2Jt3Q92i_Rue/view).

| Time | Show | Explain |
| --- | --- | --- |
| 0:00 | Architecture, public app and readiness | Traefik, FastAPI, PostgreSQL and the version served by the pod |
| 0:46 | GitHub Actions | CI gates, immutable image revision, k3s rollout and tagged-release approval |
| 2:07 | Grafana | Time range, requests by route, p95 latency, database and pod health |
| 3:27 | CloudWatch | Log group, pod stream, JSON readiness event and request-ID trace |
| 4:39 | Recap | What the deployment, live app, metrics and logs each verify |

For the seven-minute presentation, spend the extra time on the Terraform network, the blocked CI check, the backup trade-off and cost. Be ready to explain why app pod rescheduling does not establish control-plane or database failover.

Use the report appendix for the HPA load test, rolling restart, database grants, restore, and secret rotation evidence.
