# Monitoring and logging

Apply this Kustomize package from the k3s server Session Manager terminal.
It uses the same namespace and database secret as the application.

```bash
ns=dv-kalalo-inriaaltje-5353
sudo k3s kubectl apply -k observability
sudo k3s kubectl -n "$ns" get deployments,daemonsets,pods
```

Prometheus discovers both app replicas, node exporters and kube-state-metrics
through its namespace-scoped pod permissions. The PostgreSQL exporter connects
as the read-only app role. Grafana provisions the Club Budgets dashboard from
`club-budgets.json`. Both web services are cluster-local. Grafana exposes a
viewer-only dashboard and does not create an initial admin account.
Prometheus and Grafana use disposable local storage for this lab.

## Verify targets and alerts

In one server terminal, keep the port forward running:

```bash
sudo k3s kubectl -n dv-kalalo-inriaaltje-5353 port-forward svc/dv-kalalo-inriaaltje-5353-prometheus 9090:9090
```

In another server terminal:

```bash
curl -fsS 'http://127.0.0.1:9090/api/v1/query?query=up'
curl -fsS 'http://127.0.0.1:9090/api/v1/alerts'
```

For the alert drill, scale the PostgreSQL exporter Deployment to zero, wait for
the exporter alert to fire, then scale it back to one. This leaves the database
and application running. The exporter Service stays present, so Prometheus
continues to record the failed scrape. Save the firing alert and recovery output.

Grafana can be forwarded to local port 3000 on the server using its Service,
then reached from the workstation through an authorized SSM port-forwarding
session. There is no public Ingress for Grafana or Prometheus.

## Verify logs

Fluent Bit tails pod logs on both nodes, parses application JSON and uses the
EC2 instance profile to write to the Terraform-provisioned CloudWatch log group
`dv-kalalo-inriaaltje-5353-pods`. Terraform keeps logs for seven days to bound
lab usage. The node exporter exception in the Trivy ignore file applies to one
manifest with read-only host mounts for CPU and memory counters.

Send a request with a recognizable request ID:

```bash
curl -fsS -H 'X-Request-ID: club-budgets-log-demo' http://127.0.0.1/api/items
```

In CloudWatch Logs Insights, select the pod log group and run:

```text
fields @timestamp, request_id, level, message, @logStream
| filter request_id = "club-budgets-log-demo"
| sort @timestamp asc
```
