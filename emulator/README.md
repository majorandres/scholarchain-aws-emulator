# ScholarChain on AWS Emulator

Andres Popoca (apopo4), CS441 Cloud Computing, Fall 2026. AWS Emulator bonus.

Repository: https://github.com/majorandres/scholarchain-aws-emulator (branch `emulator-bonus`).

This folder documents how I used [AWS Emulator](https://github.com/aws/aws-emulator) to test parts of
ScholarChain, my CS441 project, on my own machine without an AWS bill. The repository is a copy of the
submitted project at tag `v1.0` (commit `bd5cec3`) on a branch `emulator-bonus`. The submitted repository
is unchanged. Everything here ran against the emulator's single fake account, `000000000000`.

Demonstration video: **https://youtu.be/UffjKKLcTxI**

## 1. What I tested, in one table

| # | Experiment | ScholarChain code under test | Result on the emulator |
|---|---|---|---|
| E1 | Deploy the infrastructure with Terraform | `infra/terraform/envs/emulator` (the same modules as the real `envs/course` stack) through `scripts/emulator-check.sh` | Plan: 155 to add. 125 state entries created: VPC, subnets, security groups, 5 DynamoDB tables, 7 S3 buckets, 4 SQS queues with redrive, 3 ECR repositories, IAM roles, 2 Secrets Manager containers, a Step Functions state machine, CloudWatch alarms, logs and dashboard. The S3 buckets' tag read failed (S3 Control, see section 5). |
| E2 | Add S3 Vectors, which the Phase 12 emulator root had left out as "unconfirmed" | `infra/terraform/modules/s3_vectors` | 1 vector bucket and all 5 indexes (1024 dimensions, cosine) created and listed. |
| E3 | Run the application's storage contract suite against the emulator | `AwsStoresContractSuite`: the real AWS adapters `S3ObjectStore`, `DynamoItemTable`, `S3VectorsBackend` and the Neptune loader and reader, through the same `StoresContract` tests that the in-memory and file-backed stores pass in `sbt check` | 23 of 25 passed. The 22 non-graph tests that passed on real AWS in Phase 14 also passed here. The same harness bug failed in both places. |
| E4 | Fix that harness bug and verify the fix on the emulator | `StoreHarness.scala`, `RecordingObjectStore` | Fixed: 24 of 25 pass. The only failure left is the Neptune load-and-query test. (One of four runs, the one in the video, gave 22 of 25 after an unexplained TLS error on S3 Vectors; see E4.) |
| E5 | Dead-letter queue and redrive | the SQS queues and redrive policy from `infra/terraform/modules/messaging` | 8 of 8 checks passed: a message received 5 times without being deleted moved to the DLQ, and `StartMessageMoveTask` moved it back. The live AWS runs never showed dead-letter behaviour. |

The logs of every run are in [`logs/`](logs/).

## 2. Installing and starting the emulator

My machine: Windows 11 with WSL2 (Ubuntu 22.04), Docker 29.9.2, Terraform 1.17.1, AWS CLI 2.39.3,
Java 17, sbt 1.13.1. The emulator's Rust build needs about 100 GB of disk, so I used the Docker path from
the User Guide ("Getting started with Docker"). AWS publishes no image; you build one from a short
Dockerfile that installs the official RPM:

```bash
cd emulator
docker build -t aws-emulator .        # Dockerfile in this folder; downloads the 232 MB RPM from downloads.aws.com
docker run --rm aws-emulator --version  # Version: 1.0.828, Release date: 2026.11.29
```

Start it, published on 127.0.0.1 only, with my user ID so the files it writes belong to me, and with
telemetry off:

```bash
mkdir -p ~/.aws/emulator
docker run -d --name sc-emulator --rm --user "$(id -u):$(id -g)" --memory=2g --memory-swap=2g \
  -p 127.0.0.1:9297:9297 -e HOME="$HOME" -v "$HOME/.aws/emulator:$HOME/.aws/emulator" \
  aws-emulator -p 9297 --telemetry off
curl --cacert ~/.aws/emulator/9297/ca.pem https://127.0.0.1:9297/__admin/health    # ok
```

At start the emulator writes, in `~/.aws/emulator/9297/`, a fresh access key (valid only for this run),
an SDK config file, and a self-signed certificate as `ca.pem` and, for Java, `truststore.p12`. Requests
must be SigV4-signed with that key.

[`env.sh`](env.sh) points the AWS CLI, Terraform and the SDKs at it (`AWS_ENDPOINT_URL`,
`AWS_SHARED_CREDENTIALS_FILE`, `AWS_CONFIG_FILE`, `AWS_CA_BUNDLE`, `AWS_DISABLE_HOST_PREFIX_INJECTION`,
`AWS_EC2_METADATA_DISABLED`, Region us-east-1) and unsets any real credentials. Check:

```bash
. emulator/env.sh
aws sts get-caller-identity    # Account 000000000000, arn:aws:iam::000000000000:user/emulator
```

Three safety layers keep this away from my real account: `scripts/emulator-check.sh` and the test runners
refuse to run unless `sts get-caller-identity` returns `000000000000`; the Terraform provider in
`envs/emulator` has `allowed_account_ids = ["000000000000"]`; and the emulator's credentials are not real
AWS keys.

## 3. Choosing what to test: the fidelity scores

Before testing, I checked how closely the emulator matches AWS for the services ScholarChain uses. Each
release publishes `scores.json.gz`: the share of AWS Emulator Evaluation Suite tests that pass per service.
Release v1.0.828:

| Service (ScholarChain use) | Fidelity tests passed |
|---|---|
| DynamoDB (run ledger, sessions, evidence bundles, caches) | 2,944 of 3,322 (88.6%); PutItem 989 of 996 steps |
| S3 Vectors (retrieval indexes) | 204 of 228 (89.5%); PutVectors and QueryVectors every step |
| SQS (embedding and graph-load work queues) | 1,678 of 1,977 (84.9%) |
| S3 (data lake) | 3,124 of 3,808 (82.0%) |
| ECS, ECR, Step Functions, EMR | 82.5%, 82.4%, 82.4%, 90.7% |
| Neptune data plane (bulk loader, openCypher) | **0 of 34** |

So I expected the storage layer and the queues to be testable, and the graph not to be.

## 4. The experiments

### E1. Deploying the Terraform stack (`logs/01`, `logs/02`, `logs/03`)

`infra/terraform/envs/emulator` was written in Phase 12 (decision T14) for this purpose but had only
ever been validated, never run against an emulator. It uses the same modules as the real stack, with
every provider endpoint set to `https://127.0.0.1:9297` and path-style S3.

```bash
. emulator/env.sh
bash scripts/emulator-check.sh            # preflight, account check, init, validate, plan: 155 to add. PASS
bash scripts/emulator-check.sh --apply    # applies to the emulator
```

The apply created 125 state entries (115 resources plus data sources). Then it stopped on 7 errors, one
per S3 bucket:

```
Error: listing tags for S3 (Simple Storage) Bucket (scholarchain-emulator-000000000000-reports):
operation error S3 Control: ListTagsForResource ... Get "https://000000000000.127.0.0.1:9297/v20180820/tags/...":
dial tcp: lookup 000000000000.127.0.0.1: no such host
```

The buckets were created, and their tags were stored: `aws s3api get-bucket-tagging` returns all six. But
version 6.73 of the Terraform AWS provider reads bucket tags through the S3 Control API, and the SDK always
puts the account ID in front of the S3 Control host name (`000000000000.127.0.0.1`). That host does not
exist, so the request never reaches the emulator. The User Guide lists this limitation ("Amazon S3 Control
requests don't reach the emulator"). Terraform therefore marks the 7 buckets as failed and skips what
depends on them: bucket versioning, encryption, lifecycle and policy settings, and the IAM role policies
that reference the bucket ARNs. Everything else in the plan was created and is visible with the AWS CLI
(`logs/03-inventory-after-apply.log`).

### E2. Adding S3 Vectors (`logs/04`)

The Phase 12 root left S3 Vectors out because emulator support was unknown. With the fidelity score above,
I added the real `s3_vectors` module and the `s3vectors` endpoint to `envs/emulator/main.tf`. A targeted
apply (with `-refresh=false`, because refreshing the 7 buckets hits the same S3 Control error) created
the vector bucket `scholarchain-emulator-000000000000-vectors` and its 5 indexes
(`researcher-profile-v1`, `paper-abstract-v1`, `collaboration-community-v1`, `collaboration-path-v1`,
`topic-institution-summary-v1`). With S3 Vectors in the root, a fresh `emulator-check.sh --apply` on a
new emulator plans 161 resources and creates 131 state entries in one step, vectors included (the same
7 S3 Control errors remain); this is what [`demo.sh`](demo.sh) shows.

### E3. The storage contract suite (`logs/05`)

ScholarChain's storage layer has one contract, `StoresContract` (25 tests), with three implementations:
in memory, file-backed, and AWS. `sbt check` runs the first two. The AWS one, `AwsStoresContractSuite`,
runs only when `SCHOLARCHAIN_AWS_IT=1` and was run against real AWS once, in Phase 14. Its tests cover:

- S3 objects: write with a sha256 and source reference, skip identical content, refuse different content
  under the same key, list in key order, run manifests and hash conflicts;
- the DynamoDB run ledger: conditional start (a second start never overwrites), legal status changes only,
  stages in order;
- the entity-link cache, query sessions (conditional create, expiry), evidence bundles (sha256 must match),
  the artifact registry and its by-run index;
- S3 Vectors: put, skip the same text, reject a reused key, replace with a reason, query with metadata
  filters, reject invalid vectors before any write;
- the Neptune bulk loader and openCypher reader.

[`run-storage-contract.sh`](run-storage-contract.sh) runs it against the emulator. It sets the same
configuration variables that Terraform gives the ECS tasks (`SCHOLARCHAIN_BUCKET_*`,
`SCHOLARCHAIN_TABLE_PREFIX`, `SCHOLARCHAIN_VECTOR_BUCKET`, ...). The application code is unchanged: AWS SDK
for Java 2.59 reads `AWS_ENDPOINT_URL` and the emulator's credentials file by itself. The only extra step:
Java ignores `AWS_CA_BUNDLE`, so the script builds a trust store holding the JDK's certificate authorities
plus the emulator's certificate. (The emulator's own `truststore.p12` would work too, but it replaces the
JDK's authorities, and sbt then cannot reach Maven.)

Result, compared with the Phase 14 run on real AWS:

| Tests | Real AWS, Phase 14 | AWS Emulator |
|---|---|---|
| 22 object, ledger, cache, session, evidence, registry and vector tests | 22 passed | **22 passed** |
| "object: a missing key is None, and a malformed key is refused" | failed (harness bug) | **failed the same way** |
| "graph: vertices then edges load, and the reader answers" | failed (no Neptune deployed) | failed: timed out after 30 s |
| "graph: an edge whose endpoint vertex is missing fails the load job" | failed (no Neptune deployed) | passed |
| Total | 22 passed, 3 failed | 23 passed, 2 failed |

For the storage layer, the emulator gave the same answer as AWS on every test, including the conditional
writes that protect the audit records. The emulator accepted the Neptune calls (its log shows 5 bulk loads
"admitted" and 31 openCypher queries) but the load-then-query test did not finish. With 0 of 34 Neptune
fidelity tests passing, I do not trust either graph result, including the one that passed.

### E4. Fixing a bug found on AWS, locally (`logs/07`)

The harness failure was first seen on real AWS in Phase 14 and filed for storage-engineer, but never
fixed. The emulator reproduced it for free, so I fixed it here. `RecordingObjectStore` recorded each key
for cleanup *before* calling the store. The test passes the malformed key `a//b`, which the store correctly
refuses before any S3 call; the key was already recorded, and the cleanup's own safety check
(`/run=it-` keys only) then threw `refusing to remove a//b`. The fix records a key only after the store
accepts it ([`StoreHarness.scala`](../modules/storage/src/test/scala/org/scholarchain/storage/StoreHarness.scala),
`RecordingObjectStore.putIfAbsent`).

Rerun on the emulator after the fix: **Total 25, Passed 24, Failed 1**. The malformed-key test now
passes; the only failure left is the Neptune load-and-query test. The in-memory and file-backed contract
suites, which share this harness file, still pass (`logs/08-local-contract-suites.log`).

**One run did not match.** In the run recorded for the video (`logs/demo/e3-storage-contract.log`),
the suite gave **22 of 25**: besides the Neptune test, both S3 Vectors tests failed. Every S3 Vectors call
from the JVM was refused at the TLS step (`SSLHandshakeException: PKIX path building failed`, 7 times),
while the S3 and DynamoDB calls in the same JVM, to the same endpoint, succeeded. Three other runs of the
same steps, including one on a fresh emulator straight after it (`logs/09-storage-contract-rerun.log`), gave 24 of 25 with no TLS error, and the
trust store held the emulator's certificate each time. I could not find the cause, so I report it as an
intermittent, unexplained failure rather than guess. The video shows that run, with an on-screen note.

### E5. Dead-letter queue and redrive (`logs/06`)

[`run-sqs-dlq.sh`](run-sqs-dlq.sh) uses the queues created by `modules/messaging`
(`maxReceiveCount = 5`, 120 s visibility):

1. Happy path: send, receive, delete; the queue is empty. PASS.
2. A "poison" message is received 5 times (with a 1 s visibility timeout per receive) and never deleted.
   `ApproximateReceiveCount` goes 1, 2, 3, 4, 5; the 6th receive returns nothing; the message is in
   `embedding-work-dlq` with its body unchanged. PASS.
3. `StartMessageMoveTask` from the DLQ (allowed by the module's `redrive_allow_policy`): status
   `COMPLETED`, 1 message moved, the DLQ is empty and the message is back in the work queue. PASS.

The live AWS demo could not show dead-letter behaviour (Phase 15). Here it took seconds and cost nothing.

## 5. Limitations and differences from AWS

- **S3 Control is unreachable.** SDKs put the account ID in the S3 Control host name, so those requests
  never reach `127.0.0.1`. With the Terraform AWS provider 6.x this breaks every `aws_s3_bucket` (tag read)
  and the resources that depend on the buckets. The buckets themselves work through the S3 API.
- **Neptune is not testable.** The data-plane API passes 0 of 34 fidelity tests; my graph load and query
  test did not complete. ScholarChain's graph (Neptune openCypher, bulk loader) still needs real AWS or the
  project's in-memory and file-backed graph fakes.
- **No compute.** The emulator answers the ECS, EMR and Step Functions control-plane APIs, but it does not
  run containers, Spark or Hadoop. I did not deploy the ECS services, the EMR cluster or Neptune, and I did
  not run the Step Functions pipeline, whose states start EMR steps and ECS tasks.
- **No performance, scaling, IAM enforcement or cost signal.** One emulator process, one account, one
  Region, state in memory (gone when the container stops). Nothing here measures latency, throttling,
  autoscaling or the IAM least-privilege policies; those results in the project come from real AWS.
- **Java needs a trust store.** The JVM ignores `AWS_CA_BUNDLE`; the emulator's `truststore.p12` replaces
  the JDK's authorities, so a build tool that also downloads from Maven needs a combined trust store.
- **One intermittent TLS failure.** In 1 of 4 suite runs, every S3 Vectors call from Java failed the TLS
  certificate check while S3 and DynamoDB calls worked (E4, "One run did not match"). Not reproduced.
- **Fidelity is measured, not assumed.** A passing test on the emulator means "matches the emulator";
  for the storage layer, E3 shows it also matched AWS, test for test.

## 6. Time and cost

About 2 hours of my time from download to the last experiment, most of it reading results. Emulator
startup: under 2 seconds. Terraform apply: under a minute. Storage contract suite: about 50 seconds of
tests after compiling. AWS cost: $0. The same storage suite on real AWS in Phase 14 needed a deployed base
stack, a human-run command, and a leftover-item check afterwards.

## 7. Reproducing

```bash
git clone <this repository> && cd scholarchain-aws-emulator
docker build -t aws-emulator emulator
# start the emulator (section 2), then:
. emulator/env.sh
bash scripts/emulator-check.sh --apply                # E1 and E2 (vectors are in the root now; stops on the 7 S3 Control errors)
bash emulator/run-storage-contract.sh                 # E3/E4
bash emulator/run-sqs-dlq.sh                          # E5
docker stop sc-emulator                               # everything in the emulator is discarded
```

Or run all of it with pauses, as in the video: `bash emulator/demo.sh` (it starts a fresh emulator).

## Files

- `Dockerfile`: the emulator image (from the User Guide).
- `env.sh`: environment for the CLI, Terraform and SDKs.
- `run-storage-contract.sh`: E3 and E4.
- `run-sqs-dlq.sh`: E5.
- `demo.sh`: the live demonstration in the video (a fresh emulator, then E1 to E5 with pauses).
- `logs/`: the output of every run (`logs/demo/` is the run in the video).
- Changed outside this folder: `infra/terraform/envs/emulator/main.tf` (E2) and
  `modules/storage/src/test/scala/org/scholarchain/storage/StoreHarness.scala` (E4).
