# Submission verification

The report distinguishes configuration links, observed output and checks still to run. Keep evidence free of secret values and collect it before teardown.

| Item | Evidence to attach |
| --- | --- |
| Third GitHub Release and final tag | Check the [v0.1.2 release](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/releases/tag/v0.1.2) and confirm the exact commit of the [final tag](https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform/tree/final). |
| Demo and Grafana | The [4:53 recording](demo.md) shows the running application, deployment, actual Grafana charts, and CloudWatch log events. |
| Network and runtime | Record instance-role identity, image size, container UID and SHA/semver registry tags. |
| Exact PostgreSQL privilege checks | Capture INSERT rejection for app_ro and DROP rejection for app_rw. The report already shows direct login, UPDATE denied for app_ro and a rolled-back app_rw UPDATE. |
| Rollout | Capture continuous requests during an actual image-changing deploy. The same-image post-fix restart already recorded 459 successes and zero failures. |
| Terraform | Capture the normal plan after apply. Preserve demo and backup evidence before a separately authorized destroy/reapply and final teardown. Record any Learner Lab policy denial verbatim. |
| Cost | Save a shareable AWS Pricing Calculator estimate matching [cost.md](cost.md). |

## Read-only runtime inventory

Run on the k3s server through Session Manager.

```bash
ns=dv-kalalo-inriaaltje-5353
sudo k3s kubectl get nodes -o wide
sudo k3s kubectl -n "$ns" get deploy,svc,ingress,hpa,pvc
sudo k3s kubectl -n "$ns" exec "deployment/$ns-app" -- id
aws sts get-caller-identity --query Arn --output text
aws ecr describe-images --region us-east-1 --repository-name "$ns-app" \
  --query 'reverse(sort_by(imageDetails,&imagePushedAt))[:8].[imageTags,imageSizeInBytes,imageDigest]' --output json
```

The ECR size is the compressed registry size in bytes. The role output is AWS identity metadata. Neither command prints a credential.
