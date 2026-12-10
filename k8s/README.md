# Deploy Club Budgets on k3s

Use the k3s server Session Manager terminal and its EC2 instance role. Start from a
clone of this repository. Keep the session output free of secret values.

1. Populate the existing Secrets Manager entry named
   `dv-kalalo-inriaaltje-5353-app` with a JSON object containing
   `POSTGRES_PASSWORD`, `ADMIN_PASSWORD`, `DB_PASSWORD`,
   `READONLY_PASSWORD`, `CLICKHOUSE_PASSWORD`, and `SECRET_KEY`. Use a
   different generated value for each key. Passwords must have at least 12
   characters and a symbol. The app also checks uppercase, lowercase and digits.
   The secret key must be at least 32 characters. Keep these values in Secrets Manager.
2. Build the app image with Docker and push it to the project ECR repository
   using the full commit SHA. Run these commands from the directory with the
   Dockerfile on a machine with Docker and authorized ECR access.

   ```bash
   registry="$(aws sts get-caller-identity --query Account --output text).dkr.ecr.us-east-1.amazonaws.com"
   image="$registry/dv-kalalo-inriaaltje-5353-app:$(git rev-parse HEAD)"
   aws ecr get-login-password --region us-east-1 |
     docker login --username AWS --password-stdin "$registry"
   docker build -t "$image" .
   docker push "$image"
   ```
3. From the k3s server, run `bash k8s/deploy.sh REGISTRY SHA`, replacing
   `REGISTRY` and `SHA` with the registry host and image tag from step 2.
   The script syncs Kubernetes Secrets, applies the resources and waits for rollouts.
   Refresh the ECR pull credential before deploying or scaling after its token expires
   by rerunning the script with the same SHA.
4. Check both application replicas and both datastore pods.

   ```bash
   ns=dv-kalalo-inriaaltje-5353
   sudo k3s kubectl -n "$ns" get pods,svc,ingress,hpa,pvc -o wide
   curl -fsS http://127.0.0.1/readyz
   ```

The app uses the PostgreSQL DML role. The bootstrap SQL gives table ownership
to the DDL role and grants the read-only role SELECT. Initialization runs
on a fresh PostgreSQL volume. Changing a Kubernetes Secret does not change
an existing PostgreSQL password.

PostgreSQL is pinned to the private worker and uses local-path storage. Drain
of that worker can make the database unavailable. For an app rescheduling
drill, drain the server while keeping the worker and its datastore running.
ClickHouse uses a separate local-path volume. Attachments currently use per-pod
scratch storage and require shared object storage before they can be used reliably.
