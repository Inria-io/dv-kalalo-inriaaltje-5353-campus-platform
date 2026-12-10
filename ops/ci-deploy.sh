#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 4 || ! $1 =~ ^[0-9a-f]{40}$ || ! $2 =~ ^[0-9a-f]{40}$ ]]; then
  echo "Usage: ci-deploy.sh IMAGE_SHA CONFIG_SHA EVENT RELEASE_TAG" >&2
  exit 2
fi
: "${AWS_SESSION_TOKEN:?Set a current Learner Lab session token}"
[[ ${AWS_ACCOUNT_ID:-} =~ ^[0-9]{12}$ && ${AWS_K3S_SERVER_ID:-} =~ ^i-[0-9a-f]{17}$ ]] || {
  echo "Configure the AWS account and k3s server instance ID in GitHub variables." >&2
  exit 2
}
if [[ $(aws sts get-caller-identity --query Account --output text) != "$AWS_ACCOUNT_ID" ]]; then
  echo "AWS credentials do not match the configured Learner Lab account." >&2
  exit 1
fi

image_sha=$1
config_sha=$2
event=$3
release_tag=$4
repository=dv-kalalo-inriaaltje-5353-app
registry="$AWS_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com"
image="$registry/$repository:$image_sha"

ecr_manifest() {
  local response
  response=$(aws ecr batch-get-image --repository-name "$repository" --image-ids "imageTag=$1")
  jq -er '
    if (.images | length) == 1 then .images[0].imageManifest
    elif (.failures | length) == 1 and .failures[0].failureCode == "ImageNotFound" then ""
    else error("ECR returned an unexpected lookup result") end
  ' <<<"$response"
}

manifest=$(ecr_manifest "$image_sha")
if [[ -z $manifest ]]; then
  if [[ $event != workflow_run ]]; then
    echo "No published ECR image for $image_sha. Deploy this main revision first." >&2
    exit 1
  fi
  aws ecr get-login-password | docker login --username AWS --password-stdin "$registry"
  docker build --tag "$image" .
  docker push "$image"
  docker logout "$registry"
  manifest=$(ecr_manifest "$image_sha")
  [[ -n $manifest ]]
fi

if [[ -n $release_tag ]]; then
  [[ $release_tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
  existing=$(ecr_manifest "$release_tag")
  if [[ -z $existing ]]; then
    aws ecr put-image --repository-name "$repository" --image-tag "$release_tag" \
      --image-manifest "$manifest" --query 'image.imageId' --output json
  elif [[ $existing != "$manifest" ]]; then
    echo "The immutable release tag already points to a different image." >&2
    exit 1
  fi
fi

# Only validated values are interpolated into the fixed remote command.
command=$(cat <<REMOTE
set -eu
checkout=\$(mktemp -d)
trap 'rm -rf "\$checkout"' EXIT
git clone --quiet --no-checkout https://github.com/Inria-io/dv-kalalo-inriaaltje-5353-campus-platform.git "\$checkout"
git -C "\$checkout" checkout --quiet --detach '$config_sha'
bash "\$checkout/k8s/deploy.sh" '$registry' '$image_sha'
# Traefik can briefly serve stale endpoints after Kubernetes completes rollout.
for attempt in {1..10}; do
  if bash "\$checkout/ops/healthcheck.sh" http://127.0.0.1; then
    exit 0
  fi
  if [ "\$attempt" -lt 10 ]; then
    echo "Post-rollout health check failed (attempt \$attempt/10); retrying." >&2
    sleep 5
  fi
done
echo "Ingress did not become healthy after rollback or deployment." >&2
exit 1
REMOTE
)
parameters=$(jq -cn --arg command "$command" '{commands:["bash -se <<\u0027DEPLOY\u0027\n"+$command+"\nDEPLOY"],executionTimeout:["900"]}')
command_id=$(aws ssm send-command --instance-ids "$AWS_K3S_SERVER_ID" \
  --document-name AWS-RunShellScript --comment "Deploy Club Budgets $image_sha" \
  --parameters "$parameters" --query 'Command.CommandId' --output text)

for attempt in {1..100}; do
  status=$(aws ssm list-command-invocations --command-id "$command_id" \
    --query 'CommandInvocations[0].Status' --output text)
  case "$status" in
    None|Pending|InProgress|Delayed|Cancelling) sleep 10 ;;
    *)
      aws ssm get-command-invocation --command-id "$command_id" --instance-id "$AWS_K3S_SERVER_ID" \
        --query '{Status:Status,Output:StandardOutputContent,Error:StandardErrorContent}' --output json
      [[ $status == Success ]]
      exit
      ;;
  esac
done

echo "Timed out waiting for SSM command $command_id" >&2
exit 1
