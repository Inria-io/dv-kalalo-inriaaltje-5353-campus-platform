# AWS cost estimate and teardown

Planning estimate for us-east-1, USD, 730 hours per month, before Learner Lab credits.

| Resource | Assumption | Monthly USD |
| --- | --- | ---: |
| EC2 Linux | 2 × t3.large × 730 h × $0.0832 | 121.47 |
| EBS gp3 | 2 × 25 GB × $0.08 | 4.00 |
| NAT gateway | 730 h × $0.045 | 32.85 |
| Public IPv4 | Server and NAT addresses × 730 h × $0.005 | 7.30 |
| **Baseline** | Before usage-based fees | **165.62** |

Add NAT processing, internet egress, ECR storage, S3 storage and requests, Secrets Manager, CloudWatch ingestion and storage, and any surplus T3 CPU charges separately. The estimate is an always-on baseline, not the bill for the observed Lab session.

[AWS Pricing Calculator](https://calculator.aws/) · [EC2 pricing](https://aws.amazon.com/ec2/pricing/on-demand/) · [EBS pricing](https://aws.amazon.com/ebs/pricing/) · [VPC pricing](https://aws.amazon.com/vpc/pricing/)

A saved Pricing Calculator share link and teardown output have not been recorded. Before teardown, preserve the demo and backup evidence, confirm the target account and Terraform state, and review a destroy plan. The Learner Lab policy denied the provider's S3 Object Lock read during provisioning, so capture any permission error during the final Terraform verification.
