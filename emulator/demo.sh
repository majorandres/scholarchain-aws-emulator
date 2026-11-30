#!/usr/bin/env bash
# Live demonstration for the video: a fresh emulator, then experiments E1 to E5 (see emulator/README.md).
# Pauses before each step (press Enter). Needs the aws-emulator image (docker build -t aws-emulator emulator).
# Usage: bash emulator/demo.sh
set -uo pipefail
cd "$(dirname "$0")/.."
pause() { printf '\n\033[1;36m=== %s ===\033[0m  (Enter to run)' "$1"; read -r _; }
E=infra/terraform/envs/emulator
mkdir -p emulator/logs/demo

pause "0. Start a fresh AWS Emulator in Docker (localhost only, telemetry off)"
docker rm -f sc-emulator > /dev/null 2>&1
# The emulator keeps state in memory, so the old local Terraform state no longer matches; start clean.
rm -f "$E/terraform.tfstate" "$E/terraform.tfstate.backup"
mkdir -p "$HOME/.aws/emulator"
docker run -d --name sc-emulator --rm --user "$(id -u):$(id -g)" --memory=2g --memory-swap=2g \
  -p 127.0.0.1:9297:9297 -e HOME="$HOME" -v "$HOME/.aws/emulator:$HOME/.aws/emulator" \
  aws-emulator -p 9297 --telemetry off
for i in $(seq 30); do curl -sf --cacert "$HOME/.aws/emulator/9297/ca.pem" https://127.0.0.1:9297/__admin/health && break; sleep 1; done
echo; docker ps --filter name=sc-emulator --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}\t{{.Status}}'
docker run --rm aws-emulator --version | head -2

pause "1. Point the AWS CLI at the emulator and check the account"
. emulator/env.sh
env | grep -E '^AWS_(ENDPOINT_URL|REGION|CA_BUNDLE)='
aws sts get-caller-identity

pause "E1. Deploy ScholarChain's Terraform stack to the emulator (scripts/emulator-check.sh --apply)"
bash scripts/emulator-check.sh --apply 2>&1 | tee emulator/logs/demo/e1-apply.log | sed -E 's/\x1b\[[0-9;]*m//g' \
  | grep -E '^(STEP|RESULT)|^Plan:|Apply complete|Error: listing tags' | sed -E 's/operation error S3 Control: ListTagsForResource.*lookup /S3 Control -> /' | cut -c1-150
echo "state entries: $(terraform -chdir=$E state list | wc -l)"

pause "E1. What exists in the emulator now (AWS CLI)"
echo "DynamoDB:"; aws dynamodb list-tables --query TableNames --output text | tr '\t' '\n' | sed 's/^/  /'
echo "S3:"; aws s3api list-buckets --query 'Buckets[].Name' --output text | tr '\t' '\n' | sed 's/^/  /'
echo "SQS:"; aws sqs list-queues --query QueueUrls --output text | tr '\t' '\n' | sed 's/^/  /'
echo "Step Functions:"; aws stepfunctions list-state-machines --query 'stateMachines[].name' --output text | sed 's/^/  /'
echo "Bucket tags through the S3 API (works; only S3 Control fails):"
aws s3api get-bucket-tagging --bucket scholarchain-emulator-000000000000-reports --query 'TagSet[].[Key,Value]' --output text | sed 's/^/  /'

pause "E2. S3 Vectors (module s3_vectors, added to the emulator root): the vector bucket and its indexes"
aws s3vectors list-vector-buckets --query 'vectorBuckets[].vectorBucketName' --output text | sed 's/^/  /'
aws s3vectors list-indexes --vector-bucket-name scholarchain-emulator-000000000000-vectors --query 'indexes[].indexName' --output text | tr '\t' '\n' | sed 's/^/  /'

pause "E3/E4. Run ScholarChain's storage contract suite against the emulator"
bash emulator/run-storage-contract.sh emulator/logs/demo/e3-storage-contract.log 2>&1 \
  | sed -E 's/\x1b\[[0-9;]*m//g' | grep -E 'AwsStoresContractSuite finished:|==> X|Passed: Total|Failed: Total' | cut -c1-140

pause "E5. SQS dead-letter queue and redrive"
bash emulator/run-sqs-dlq.sh emulator/logs/demo/e5-sqs-dlq.log

pause "Done. Stop the emulator (everything in it is discarded)"
docker stop sc-emulator
