# Demo recording and defence

Record for 3–5 minutes. Keep credentials and secret values out of frame.

| Time | Show | Explain |
| --- | --- | --- |
| 0:00–0:40 | Architecture, public app and /readyz | Traefik, private database and two k3s nodes |
| 0:40–1:30 | Successful main deployment and approved release | Immutable SHA images and production approval |
| 1:30–2:20 | HPA, rolling restart and rollback evidence | Scale from two to four and verify successful requests |
| 2:20–3:20 | Grafana, Prometheus and CloudWatch | RED metrics and tracing one request ID |
| 3:20–4:15 | PostgreSQL grants, restore and secret rotation | Least privilege, recovery and readiness after rotation |

For the seven-minute presentation, spend the extra time on the Terraform network, the blocked CI check, the backup trade-off and cost. Be ready to explain why app pod rescheduling does not establish control-plane or database failover.

Recording link pending. Grafana's configured panels and Prometheus targets have been verified through their APIs. UI capture remains pending because JavaScript downloads timed out through the workstation SSM tunnel.
