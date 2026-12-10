# ADR 0001 — Use two k3s nodes on EC2

## Context
The variant requires a server and an agent. Learner Lab restricts managed services and available credit.

## Decision
Terraform bootstraps one k3s server in the public subnet and an agent in the private subnet. Traefik exposes HTTP, and Systems Manager provides administrative access.

## Alternatives and trade-offs
Managed Kubernetes adds control-plane cost. A single k3s node cannot demonstrate rescheduling across nodes. The chosen topology has one control plane and node-local volumes, which limit recovery from a node loss.

[Terraform compute](../../terraform/aws/compute.tf)
