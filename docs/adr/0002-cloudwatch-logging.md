# ADR 0002 — Ship pod logs with Fluent Bit

## Context
The variant requires cloud logging with Fluent Bit. Request IDs must be searchable after pods are replaced.

## Decision
A Fluent Bit DaemonSet reads container logs and ships them to CloudWatch Logs. The log group retains entries for seven days.

## Alternatives and trade-offs
Local kubectl logs are tied to pod lifetime. Loki would add another storage and query service and does not match the assigned stack. CloudWatch provides retention and search with ingestion charges.

[Logging configuration](../../observability/logging.yaml)
