# Changelog

## [v0.1.2](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/releases/tag/v0.1.2)

- Keep terminating application pods running for ten seconds while ingress routing updates.
- Display the application owner and immutable image revision on the Kubernetes homepage.
- Add project deployment, architecture, operations, cost and demonstration documentation.
- Link the complete application, deployment, Grafana and CloudWatch walkthrough.

## [v0.1.1](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/releases/tag/v0.1.1)

- Retry ingress health checks after a Kubernetes rollout before marking deployment failed.
- Verify deployment and release on commit `8c03b77`.

## [v0.1.0](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/releases/tag/v0.1.0)

- Deploy immutable ECR images through GitHub Actions and AWS Systems Manager.
- Require production approval for tag releases and manual rollback.
- Include scheduled PostgreSQL backups, metrics dashboards, alerting and centralized logs.
