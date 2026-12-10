# AWS Academy infrastructure

This Terraform root targets the Learner Lab in N. Virginia (us-east-1).
It uses the supplied LabInstanceProfile and does not create IAM roles or access keys.

- Public subnet: k3s server and HTTP ingress on port 80.
- Private subnet: k3s agent. The NAT gateway supplies outbound access and exposes no inbound service.
- TCP 6443 and 10250 and UDP 8472 are limited to cluster nodes. There is no public SSH or database rule.
- EC2 user data installs k3s. The server writes the secure agent token to Secrets Manager and the agent reads it with its instance role.
- ECR stores immutable image tags. The private backup bucket expires objects after 14 days. CloudWatch keeps pod logs for seven days once Fluent Bit starts shipping them.

## Review before provisioning

Start the lab and use its authenticated terminal or configure a local AWS CLI profile with the current temporary lab credentials. Verify the session privately with `aws sts get-caller-identity`. Keep credentials, Terraform plans, and state out of Git.

From this directory:

```bash
terraform init
terraform validate
terraform plan -out=lab.tfplan
```

Review the plan and lab budget before applying it. Defaults are two Linux t3.large instances, 25 GB gp3 per node, and one NAT gateway. The always-on compute and networking baseline is about USD 0.22 per hour, or USD 0.89 per four hours, before storage, logs, secrets, and data charges. Use the [AWS Pricing Calculator](https://calculator.aws/) for a full estimate. A NAT gateway and retained storage can consume credits even while EC2 instances are stopped.

## Verify and tear down

After applying the reviewed plan, use Systems Manager Session Manager if permitted by the lab. On the server, run `sudo k3s kubectl get nodes -o wide` to check both nodes. Check `sudo journalctl -u k3s` on the server, `sudo journalctl -u k3s-agent` on the agent, and `sudo tail -n 60 /var/log/cloud-init-output.log` for bootstrap errors.

The application, database, backups, and Fluent Bit workloads are deployed separately. Keep the state in the same trusted workspace for repeat runs and teardown. Before destroying the infrastructure, export any evidence and backups you need. The bucket must be empty before Terraform can remove it. Teardown removes both lab secrets without a recovery window, so recreate their values outside Terraform if you rebuild.
