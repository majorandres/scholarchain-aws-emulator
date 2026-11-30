#!/usr/bin/env bash
# Runs ScholarChain's storage contract suite (AwsStoresContractSuite, phase-07 L13) against AWS Emulator.
# The suite is the same StoresContract that the in-memory and file-backed stores pass in `sbt check`;
# here its AWS adapters (DynamoItemTable, S3ObjectStore, S3VectorsBackend, the Neptune loader and
# reader) talk to the emulator instead of AWS. Prerequisites: the emulator is running on port 9297
# and infra/terraform/envs/emulator is applied (see emulator/README.md).
# Usage: bash emulator/run-storage-contract.sh [log file]
set -euo pipefail
cd "$(dirname "$0")/.."
. emulator/env.sh
log="${1:-emulator/logs/05-storage-contract.log}"

# Refuse anything but the emulator account, like scripts/emulator-check.sh.
[[ "$(aws sts get-caller-identity --query Account --output text)" == "000000000000" ]] || {
  echo "REFUSED: not the emulator account" >&2
  exit 2
}

# Java does not read AWS_CA_BUNDLE. Build a trust store with the JDK's CAs plus the emulator's
# certificate (re-created at every emulator start), so sbt can still reach Maven.
ts=/tmp/scholarchain-emulator-truststore.p12
rm -f "$ts"
keytool -importkeystore -noprompt -srckeystore "$(dirname "$(readlink -f "$(command -v java)")")/../lib/security/cacerts" \
  -srcstorepass changeit -destkeystore "$ts" -deststoretype PKCS12 -deststorepass changeit > /dev/null 2>&1
keytool -importcert -noprompt -alias aws-emulator -file "$AWS_CA_BUNDLE" -keystore "$ts" -storepass changeit > /dev/null
export JAVA_TOOL_OPTIONS="-Djavax.net.ssl.trustStore=$ts -Djavax.net.ssl.trustStorePassword=changeit -Djavax.net.ssl.trustStoreType=PKCS12"

# The gate of the suite (StoreHarness.scala: SCHOLARCHAIN_AWS_IT=1 and a non-empty AWS_PROFILE).
export SCHOLARCHAIN_AWS_IT=1 AWS_PROFILE=default
# The application's configuration, as envs/course passes it to ECS (common_environment).
p=scholarchain-emulator
export SCHOLARCHAIN_AWS_REGION=us-east-1 SCHOLARCHAIN_TABLE_PREFIX=$p
export SCHOLARCHAIN_VECTOR_BUCKET=$p-000000000000-vectors SCHOLARCHAIN_EMBEDDING_DIMENSION=1024
for b in raw curated graph rag artifacts logs reports; do
  export "SCHOLARCHAIN_BUCKET_${b^^}=$p-000000000000-$b"
done
export SCHOLARCHAIN_ANTHROPIC_SECRET_ID=scholarchain/anthropic-api-key SCHOLARCHAIN_VOYAGE_SECRET_ID=scholarchain/voyage-api-key
# Neptune is not deployed (its data-plane API fails every emulator fidelity test). These point the
# graph tests at the emulator endpoint so their result shows what the emulator does with them.
export SCHOLARCHAIN_NEPTUNE_ENDPOINT=127.0.0.1 SCHOLARCHAIN_NEPTUNE_PORT=9297
export SCHOLARCHAIN_NEPTUNE_LOAD_ROLE_ARN=arn:aws:iam::000000000000:role/scholarchain-emulator-neptune-load

# sbt needs a runtime directory (WSL can drop /run/user/<uid>).
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/sbt-run-$(id -u)}"
[[ -d "$XDG_RUNTIME_DIR" ]] || { export XDG_RUNTIME_DIR=/tmp/sbt-run-$(id -u); mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"; }

mkdir -p "$(dirname "$log")"
echo "START $(date -u +%FT%TZ) endpoint=$AWS_ENDPOINT_URL account=000000000000" | tee "$log"
set +e
sbt -batch -no-colors storageAwsIt 2>&1 | tee -a "$log"
rc=${PIPESTATUS[0]}
echo "END $(date -u +%FT%TZ) sbt exit=$rc" | tee -a "$log"
exit "$rc"
