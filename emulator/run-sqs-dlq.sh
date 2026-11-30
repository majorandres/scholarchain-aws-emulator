#!/usr/bin/env bash
# SQS experiment against AWS Emulator, on the queues that infra/terraform/modules/messaging creates:
#  1. happy path: send, receive, delete -> the queue is empty;
#  2. poison message: received max_receive_count (5) times and never deleted -> on the next receive
#     it is in the dead-letter queue, not the work queue;
#  3. redrive: move it back from the DLQ with StartMessageMoveTask (allowed by the DLQ's
#     redrive_allow_policy "byQueue").
# The live Phase 15 runs never showed dead-letter behaviour; this is the first test of it.
# Usage: bash emulator/run-sqs-dlq.sh [log file]
set -uo pipefail
cd "$(dirname "$0")/.."
. emulator/env.sh
log="${1:-emulator/logs/06-sqs-dlq.log}"
exec > >(tee "$log") 2>&1
[[ "$(aws sts get-caller-identity --query Account --output text)" == "000000000000" ]] || { echo "REFUSED: not the emulator"; exit 2; }

ok=0; bad=0
check() { if [[ "$2" == "$3" ]]; then echo "PASS $1 (got $2)"; ok=$((ok+1)); else echo "FAIL $1 (expected $3, got $2)"; bad=$((bad+1)); fi; }
depth() { aws sqs get-queue-attributes --queue-url "$1" --attribute-names ApproximateNumberOfMessages ApproximateNumberOfMessagesNotVisible \
  --query 'Attributes.[ApproximateNumberOfMessages,ApproximateNumberOfMessagesNotVisible]' --output text | awk '{print $1+$2}'; }

Q=$(aws sqs get-queue-url --queue-name scholarchain-emulator-embedding-work --query QueueUrl --output text)
D=$(aws sqs get-queue-url --queue-name scholarchain-emulator-embedding-work-dlq --query QueueUrl --output text)
DARN=$(aws sqs get-queue-attributes --queue-url "$D" --attribute-names QueueArn --query Attributes.QueueArn --output text)
echo "work queue: $Q"; echo "dead-letter queue: $D"
aws sqs purge-queue --queue-url "$Q" 2>/dev/null; aws sqs purge-queue --queue-url "$D" 2>/dev/null; sleep 1
echo "== settings from Terraform"
aws sqs get-queue-attributes --queue-url "$Q" --attribute-names VisibilityTimeout RedrivePolicy --query Attributes --output json
max=$(aws sqs get-queue-attributes --queue-url "$Q" --attribute-names RedrivePolicy --query Attributes.RedrivePolicy --output text | python3 -c 'import json,sys; print(json.load(sys.stdin)["maxReceiveCount"])')
check "maxReceiveCount from the messaging module" "$max" "5"

echo "== 1. happy path"
aws sqs send-message --queue-url "$Q" --message-body '{"unitId":"good-1"}' --query MessageId --output text
r=$(aws sqs receive-message --queue-url "$Q" --wait-time-seconds 1 --output json)
h=$(echo "$r" | python3 -c 'import json,sys; m=json.load(sys.stdin).get("Messages",[]); print(m[0]["ReceiptHandle"] if m else "")')
check "message received" "$([[ -n "$h" ]] && echo yes || echo no)" "yes"
aws sqs delete-message --queue-url "$Q" --receipt-handle "$h"
check "work queue empty after delete" "$(depth "$Q")" "0"

echo "== 2. poison message: receive ${max} times, never delete (visibility 1 s per receive)"
aws sqs send-message --queue-url "$Q" --message-body '{"unitId":"poison-1"}' --query MessageId --output text
for i in $(seq "$max"); do
  n=$(aws sqs receive-message --queue-url "$Q" --visibility-timeout 1 --wait-time-seconds 2 --attribute-names ApproximateReceiveCount \
      --query 'Messages[0].Attributes.ApproximateReceiveCount' --output text)
  echo "receive $i: ApproximateReceiveCount=$n"
  sleep 1.5
done
n=$(aws sqs receive-message --queue-url "$Q" --wait-time-seconds 2 --query 'length(Messages || `[]`)' --output text)
check "receive $((max+1)) returns nothing from the work queue" "$n" "0"
sleep 1
check "the poison message is in the DLQ" "$(depth "$D")" "1"
body=$(aws sqs receive-message --queue-url "$D" --visibility-timeout 1 --wait-time-seconds 1 --query 'Messages[0].Body' --output text)
check "DLQ message body" "$body" '{"unitId":"poison-1"}'
sleep 1.5

echo "== 3. redrive the DLQ back to the work queue (StartMessageMoveTask)"
if t=$(aws sqs start-message-move-task --source-arn "$DARN" --output text 2>&1); then
  echo "task: $t"
  for i in $(seq 10); do [[ "$(depth "$D")" == "0" ]] && break; sleep 1; done
  aws sqs list-message-move-tasks --source-arn "$DARN" --query 'Results[0].[Status,ApproximateNumberOfMessagesMoved]' --output text
  check "DLQ empty after redrive" "$(depth "$D")" "0"
  check "message back in the work queue" "$(depth "$Q")" "1"
else
  echo "StartMessageMoveTask failed: $t"; bad=$((bad+1))
fi
aws sqs purge-queue --queue-url "$Q" 2>/dev/null
echo "RESULT: $ok passed, $bad failed"
[[ $bad -eq 0 ]]
