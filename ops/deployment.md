# Deploy and release on AWS Learner Lab

GitHub-hosted runners build the application and push a SHA-tagged image to ECR
after CI passes on the current main revision. AWS Systems Manager Run Command
runs the checked-in deployment and health checks on the k3s server. The server
uses its instance role to fetch application secrets and registry credentials.

## Configure GitHub

1. Under Settings → Secrets and variables → Actions → Variables, set
   `AWS_ACCOUNT_ID` and `AWS_K3S_SERVER_ID` from the active Learner Lab and
   Terraform's server output. Update the instance ID after a rebuild.
2. Under Settings → Environments, create `lab` and restrict deployments to
   the main branch. Create `production` and configure **Required reviewers**.
   Allow main for manual rollbacks and tags matching `v*` for releases.
3. Add `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, and `AWS_SESSION_TOKEN`
   as environment secrets in both environments. Use only the current
   Learner Lab credentials. Rotate all three when the session changes.
4. Verify that the lab identity can use ECR and SSM Run Command on the server,
   and that the server is registered with SSM. An authorized smoke test is
   to run `hostname` against the server using `AWS-RunShellScript`.
   If the lab denies it, capture the exact denied action before continuing.

No permanent AWS credentials are needed. An expired lab session or a reviewer
delay can require updating the secrets before rerunning the workflow.

## Deploy, release and roll back

- Merge a PR to main. After the main CI run passes, open **Actions → AWS deployment**
  and check the ECR image, SSM output, Kubernetes rollout, and health probes.
- After the selected main revision has been deployed, push a semver tag
  such as `v0.1.0` for that commit. Approve the production job in GitHub.
  The workflow adds the semver tag to the already-built image and publishes a
  GitHub Release after successful deployment.
- To roll back, select **Run workflow** on main and enter a previously published
  full commit SHA. Approve production and check the Deployment image and
  health. The workflow uses configuration from main and deploys the selected
  immutable application image. Use an earlier image compatible with the
  current database schema.

The lab uses one cluster for the approved release and main deployments.
GitHub environments gate release and rollback jobs. This lab has no separate
production cluster.
