# ADR 0003 — Sync Secrets Manager values during deployment

## Context
Learner Lab limits IAM provisioning, and application and database credentials must be managed centrally.

## Decision
The k3s server uses its instance role to read Secrets Manager. The deploy script validates values and applies separate Kubernetes Secrets for application and database consumers.

## Alternatives and trade-offs
Manual synchronization risks drift. External Secrets Operator adds a controller and identity integration. Deployment-time sync requires coordinated database password rotation and a pod refresh for consumers using environment variables.

[Sync implementation](../../k8s/deploy.sh)
