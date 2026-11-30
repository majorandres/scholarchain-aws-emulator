# ScholarChain

> **AWS Emulator bonus.** This repository is a copy of the submitted ScholarChain project (tag `v1.0`,
> commit `bd5cec3`) with experiments that test it on AWS Emulator. The write-up, scripts and logs are in
> [`emulator/README.md`](emulator/README.md). The rest of this README is the submitted project's, unchanged.

**Student:** Andres Popoca, apopo4@uic.edu

**Problem statement.** Collaboration questions about researchers ("who are this person's direct coauthors, which community are they in, what path connects two people, who bridges two groups") cannot be answered reliably from a flat bibliography: the same person appears under several spellings and identifiers, the same work appears in several sources, and a fluent language model can state a collaboration that no record supports. ScholarChain builds a temporal weighted coauthorship graph from DBLP plus three open scholarly enrichment datasets (OpenAlex, Crossref, ORCID) with Hadoop MapReduce and Apache Spark on Amazon EMR, resolves identities while preserving uncertainty, loads the result into Amazon Neptune, Amazon DynamoDB, ordinary Amazon S3 and Amazon S3 Vectors, and answers questions through runtime agents behind RESTful microservices. Every number in an answer comes from the graph and metric stores. Every claim cites an evidence item, and a claim that no evidence supports is removed, weakened or labelled (`CLAUDE.md`, "Architecture invariants" and "Provenance").

**Architecture summary.** A batch path and a runtime path, joined by versioned files in S3 (full diagrams, with the reason for each technology, are in [docs/architecture.md](docs/architecture.md)):

- Batch: DBLP and the enrichment files, then Hadoop MapReduce jobs (parse, normalize, block, author teams, coauthor pairs), then entity resolution (scored decisions, bounded model adjudication), then Spark (graph construction and the metrics P_r, C_r, T_r, A_r, M_r and W_r, kept separate), then the storage loaders for Neptune, DynamoDB, S3 and S3 Vectors. Data lineage from a DBLP record to an answer claim: [docs/data-lineage.md](docs/data-lineage.md).
- Runtime: an API on Amazon ECS Fargate behind Amazon API Gateway. A typed query plan uses allowlisted operations and parameterized openCypher templates, retrieval fuses graph and vector results, a model writes the explanation, and a verifier checks each claim against the evidence bundle. The route reference is [docs/api.md](docs/api.md).
- Infrastructure: Terraform under `infra/terraform/`, applied only by the human with the admin profile. Threats and controls: [docs/threat-model.md](docs/threat-model.md). AWS limits the design relies on: [docs/service-limits.md](docs/service-limits.md).

**Agentic workflow summary.** Every artifact in this repository is produced through a controlled agentic workflow. The main Claude Code session is the orchestrator. Eighteen specialist subagents under `.claude/agents/` own disjoint artifact classes (one writer per path). Hooks, permission rules, tests, reviews and human gates constrain them: a guard hook blocks destructive commands and writes outside an agent's fence, a stop hook refuses completion until `sbt check` has passed after the last source change, and a human accepts each phase and records the accepted commit under `docs/agent-runs/phase-NN/`. The ownership map is [docs/agents.md](docs/agents.md). The shared rules are [CLAUDE.md](CLAUDE.md). The factory evaluation is in [docs/evaluation.md](docs/evaluation.md) (group 6).

ScholarChain is a Scala 3, Hadoop MapReduce, Apache Spark, AWS and Graph-RAG project (`CLAUDE.md`). Code commit for this submission: `7fb89aa` (the code commit, and the Phase 16 follow-up commit that records the accepted hash; the Phase 16 accepted commit is `97093696f62f4e5dcf20b6adbf3dee4685962d67`, section 1; Phase 17 changes documentation only).

Key links (spec: "A link in the README should point to each item"):

| Item | Link or status |
|---|---|
| Final report | [reports/final-report.md](reports/final-report.md) (written in Phase 17 wave B1-b) |
| Demonstration video | https://youtu.be/WXBWYnAM2uk |
| Deployed application | Not available. The runtime stack was destroyed by the human's toggles-off deploy on 2026-11-28 (Phase 15 gate; `docs/agent-runs/phase-15/final-report.md` section 9). That plan destroyed 31 resources: Neptune 9, network 3 (the NAT gateway, its Elastic IP and the app egress route) and runtime_compute 19 (the `api` and `worker-service` ECS services, the API Gateway default route and the rest of the runtime); the preflight found no active EMR cluster (`docs/agent-runs/phase-15/human-approvals.md`, "W2-T"). The final cleanup was run by the human on 2026-11-29 (section 8.7). No URL is served. All 22 demonstration items were recorded, on the human's statement (`docs/agent-runs/phase-17/orchestrator-notes.md`, section "P17-H8"; no recording is in the repository): items 11, 14, 15, 18 and the item 22 before-listing on 2026-11-28 on the full stack; items 9, 10, 12, 13, 19, 20 and 21 on 2026-11-29 before the final cleanup (corrected by P17-H10, `docs/agent-runs/phase-17/orchestrator-notes.md`, section "P17-H10": items 9, 12, 13 and 19 were recorded from archived local files, not live AWS reads, and are labelled ARCHIVED; items 10 and 20 were not live recordings either; the live recordings are only items 11, 14, 15, 18, the item 22 before-listing and item 22b); and item 22b at 20:03 UTC on 2026-11-29 after the cleanup. See [docs/demo-script.md](docs/demo-script.md) |
| Deliverable index (D01 to D20) | [docs/deliverables.md](docs/deliverables.md), and section 12 below |
| Archived experiment results | [experiments/results/phase-15/](experiments/results/phase-15/) (`aws`, with [derived tables](experiments/results/phase-15/derived/tables.md)); [experiments/results/phase-16/](experiments/results/phase-16/) (evaluation outputs, frozen, `SHA256SUMS`); [docs/agent-runs/phase-14/evidence/](docs/agent-runs/phase-14/evidence/) and [docs/agent-runs/phase-15/evidence/](docs/agent-runs/phase-15/evidence/) (records archived by `scripts/archive-evidence.sh`); write-up: [docs/evaluation.md](docs/evaluation.md) |
| Instructor-approved deviations | [docs/agent-runs/instructor-approval-2026-11-19.md](docs/agent-runs/instructor-approval-2026-11-19.md) (conditions A1 to A11: scaled-down AWS runs at about 10k and 50k works, at most 10k vectors, two-point EMR resource scaling, the 294-pair gold set, Anthropic and Voyage providers); the Scala 2.12 split for Spark jobs ([CLAUDE.md](CLAUDE.md) "Version compatibility", instructor Q&A of 2026-10-22); and the deadline extension to Monday 2026-11-30 20:00 CST, announced by the instructor (a Teams announcement; the human relayed it on 2026-11-24, [docs/agent-runs/phase-14/decisions.md](docs/agent-runs/phase-14/decisions.md) lines 618 to 622, K28; no screenshot is in the repository). See section 12 |
| Repository URL | https://github.com/majorandres/scholarchain |
| Final tag and commit | v1.0. Release manifest: [reports/releases/release-manifest.json](reports/releases/release-manifest.json) (written in Phase 17 from records only; it names the code commit `7fb89aa`) |
| Cleanup inventories | [before, 189 entries](docs/agent-runs/phase-17/logs/cleanup/inventory-before.txt); [after, 39 entries](docs/agent-runs/phase-17/logs/cleanup/inventory-after.txt) (section 8.7) |

Contents:

1. [What ScholarChain is, and where the project stands](#1-what-scholarchain-is-and-where-the-project-stands)
2. [Build and test from a fresh clone](#2-build-and-test-from-a-fresh-clone)
3. [Agent catalog](#3-agent-catalog)
4. [Reproducing the agentic workflow](#reproducing-the-agentic-workflow)
5. [A bounded reproduction exercise](#5-a-bounded-reproduction-exercise)
6. [Version record](#6-version-record)
7. [External requirements](#7-external-requirements)
8. [Reproducing the build, deployment and experiments (the scripts)](#8-reproducing-the-build-deployment-and-experiments-the-scripts)
9. [Known limits](#9-known-limits)
10. [Security](#10-security)
11. [Replay record: who ran which command](#11-replay-record-who-ran-which-command)
12. [Deliverable index and submission checklist](#12-deliverable-index-and-submission-checklist)

## 1. What ScholarChain is, and where the project stands

### Modules

Nine sbt projects, defined in `build.sbt`. The dependency graph is in the table in `CLAUDE.md` ("Module dependency boundaries") and must stay acyclic.

| sbt project | Directory | Owner | Role |
|---|---|---|---|
| `core` | `modules/core` | domain-engineer | Shared records, stable IDs, serialization and configuration contracts. Scala 3 project whose sources also compile under Scala 2.12.18. |
| `hadoop` | `modules/hadoop` | hadoop-engineer | MapReduce parsing, normalization, blocking, author teams, coauthor pairs. |
| `entityResolutionKeys` | `modules/entity-resolution/keys` | entity-resolution-engineer | Pure blocking-key and match-feature functions that Hadoop jobs call. |
| `entityResolution` | `modules/entity-resolution` | entity-resolution-engineer | Match scoring policy, thresholds, bounded LLM adjudication, gold-set evaluation. |
| `sparkAnalytics` | `modules/spark` | spark-engineer | Graph construction and graph analytics. Scala 2.12.18, to match EMR's Spark. |
| `storage` | `modules/storage` | storage-engineer | Storage ports, adapters and loaders. |
| `rag` | `modules/rag` | rag-engineer | Query plans, retrieval fusion, evidence bundles, claim verification. |
| `services` | `modules/services` | service-engineer | REST routes and runtime composition. |
| `integrationTests` | `tests` | test-engineer | Cross-module tests. Does not depend on `sparkAnalytics`. |

Source state: all nine projects have source and tests. Each module has a README with its contract (`modules/*/README.md`; `modules/entity-resolution/keys/README.md` for the blocking-key sub-project). `tests/` holds the cross-module tests (`tests/contracts`, `tests/integration`, `tests/adversarial`).

Batch stages pass data through versioned files, never through code dependencies. The flow is Hadoop, then entity resolution, then Spark, then storage loaders (`CLAUDE.md`).

### Phase status

Read from `docs/agent-runs/phase-NN/human-gate.md` and `commit.txt` on 2026-11-29. Every phase from 00 to 16 has a recorded human decision. Phase 17 (documentation, final review and release) is in progress: its gate and commit are the human's and are not recorded yet. Phase 12 ran early, in parallel with Phase 06 (decision T1). The full agent-run record of each phase, with the files each folder holds, is indexed in [docs/deliverables.md](docs/deliverables.md) ("Agent-generated deliverable evidence").

| Phase | Subject | Recorded decision | Accepted commit (`commit.txt`) |
|---|---|---|---|
| 00 | Plant the seed agent | ACCEPTED after repair-01 | `83973f12a83b2fff11fbb7834e258ebd9662fc66` |
| 01 | The agent system (agents, hooks, permissions, commands, MCP) | ACCEPTED after repair-07 | `efdf605a00c6b9b7c81c802585fc5e1d8a949bde` |
| 02 | Project skeleton, build and quality gates | ACCEPTED after repair-02 | `06dbb2c87eee785704a0cd683deb251a5e80c355` |
| 03 | Contracts, configuration and dataset manifest | ACCEPTED after repair-03 | `6f96a96157e6faf599310c2bd75e51bd973dc8df` |
| 04 | Raw ingestion and Hadoop MapReduce | ACCEPTED after repair-02 | `eaf54f892ea7545ab2f18d4b9af2968f97a5a67f` |
| 05 | Entity resolution and the gold-set evaluation | ACCEPTED after Part B repair-01 | `20673c393901cb35a5f6572fcdbcbffe07aec62b` |
| 06 | Spark analytics, jobs 1 to 11 | ACCEPTED | `fd6cd14d71faccc50d58b6e2923a3edea649f083` |
| 07 | The storage layer and the loader | ACCEPTED after repair-01 | `38937aab539a3fbdc865e1f504e167ac3cb4d6e5` |
| 08 | Embeddings and semantic context | ACCEPTED after repair-01 | `850fbb0b017ba9dd77b46aa03843e8d1ffbfaf97` |
| 09 | The Graph-RAG runtime | ACCEPTED after wave 4 and its repair round | `f71f9d840483a6cd2c1091b4ff5abdfbd7981342` |
| 10 | The RESTful microservices | ACCEPTED after wave 4 and its repair round | `263e5a7f1934bde7d982cadf884bb5d963770a24` |
| 11 | Adversarial testing and the full repository review | ACCEPTED after two repair rounds | `d5f0f0d59e39fec10df24186d92d14c1b04a5e58` |
| 12 | AWS infrastructure in Terraform (run early, in parallel with Phase 6) | ACCEPTED after repair-01 | `aa5e784cd05f35b8b6040ca55f55c9e97d6f0401` |
| 13 | Reproducible build, deployment and experiment automation | ACCEPTED after one repair round | `a35a9195a30f333753e9da94c388c801e7fd908e` |
| 14 | Apply and deploy through human approval | ACCEPTED, with the cost overrun recorded | `86d43a4b5bdd7639a067d2752d0dea25705c7ee0` |
| 15 | Run the data pipeline and elasticity experiments | ACCEPTED, with instructor condition A10 recorded as NOT MET on the strict basis | `c12541fb24e481567e1d451d0ed2f5a18c44ba2f` |
| 16 | Evaluate data quality, retrieval, answers and the agentic factory | ACCEPTED | `97093696f62f4e5dcf20b6adbf3dee4685962d67` |
| 17 | Documentation, final review and release | ACCEPTED | `3250337b875c840118aa45ba0d20b964498882e8` |

This section was rewritten in Phase 17 (it had last been updated at Phase 07; the earlier staleness notice is closed).

What exists, and its evidence label (A11 of the instructor approval keeps `local`, `fixture` and `aws` evidence apart):

- **aws:** the human applied the Terraform stacks, ran the bounded pipeline on EMR and loaded Neptune, DynamoDB, S3 and S3 Vectors in Phases 14 and 15, under approved plans (`reports/deployments/2026-11-23-course.md`; `docs/agent-runs/phase-14/human-approvals.md`; `docs/agent-runs/phase-15/human-approvals.md`). Phase 14 ran a small real-DBLP slice end to end (run `ap7-tier-small-8`, 8,306,611 Neptune vertices and 19,796,466 edges loaded, verification 12/12, 500 vectors; `docs/agent-runs/phase-14/final-report.md` section 2). Phase 15 ran the experiments A to F-api (`docs/agent-runs/phase-15/final-report.md` section 1).
- **local and fixture:** `sbt check` (unit, contract, integration and adversarial tests; AWS-free), the 102k-work local pipeline of Phases 4 to 6, and the recorded model fixtures. The instructor's approval says these do not replace the cloud runs.
- **Not running now:** the runtime stack was destroyed on 2026-11-28 and the final cleanup was run by the human on 2026-11-29 (section 8.7), so nothing bills by the hour. The stores that remained until then are listed in `docs/agent-runs/phase-15/final-report.md` section 9.
- **Not implemented (optional parts):** OpenSearch (no module; `infra/terraform/README.md`, "Optional OpenSearch: not deployed"), and GitHub Actions (no `.github/workflows/`; decision U11 of `docs/agent-runs/phase-13/prompt.md`). Experiment F's optional worker part (`exp-f-failure-recovery`) and experiment D at concurrency 100 (`exp-d-query-load-c100`) were not run (`docs/agent-runs/phase-15/final-report.md` section 1). Section 9 lists the other known gaps.
- `scripts/` holds the automation: `check.sh`, `package.sh`, `plan.sh`, `deploy.sh`, `smoke-test.sh`, `run-bounded-pipeline.sh`, `run-experiment.sh`, `archive-evidence.sh`, `cleanup.sh` and `rollback.sh`, plus `emulator-check.sh`, `lib/`, `emr/` and `tests/`. Section 8 documents them. The human ran them against AWS in Phases 14 and 15; agents ran only the local ones (section 11).
- The final report is [reports/final-report.md](reports/final-report.md), and the release manifest is [reports/releases/release-manifest.json](reports/releases/release-manifest.json), both written in Phase 17. The manifest cites a source record next to every value and lists the fields that have no record.

## 2. Build and test from a fresh clone

None of this needs an AWS account, an AWS profile, an Anthropic API key, a Claude Code sign-in or the network after dependencies are resolved. Tests tagged `Aws` or `AwsIntegration` are excluded from `sbt check` (`build.sbt`, `commonSettings` and the `contractTests` alias).

### Prerequisites

| Tool | Version | Source |
|---|---|---|
| JDK | 17 (Corretto 17 on EMR; the development machine ran OpenJDK 17.0.21.1, see section 6) | `CLAUDE.md` "Version compatibility"; `build.sbt` sets `--release 17` |
| sbt | `1.13.1`, pinned by `sbt.version` | `project/build.properties` |
| Scala | 3.3.9 for every project except `sparkAnalytics`; 2.12.18 for `sparkAnalytics` | `project/Dependencies.scala` (`Versions.scala3`, `Versions.scala212`) |
| scalafmt | 3.11.5 (run by the sbt plugin, no separate install) | `.scalafmt.conf`, `project/plugins.sbt` |
| Python 3 | for `datasets/scripts/*.py` (3.10.12 observed; no minimum is recorded in the repository) | `datasets/README.md` |
| Docker | only for `sbt dockerLocal` (`dockerBuildLocal`) and `scripts/package.sh`, which must find a running Docker. Not installed in the environment recorded on 2026-11-20 (section 6); the human's packaging in Phases 13 to 15 produced the package records. Not needed for `check` | `build.sbt` (`dockerBuildLocal`); `scripts/package.sh` header |
| Terraform, AWS CLI v2, `jq`, `shellcheck`, `curl`, `openssl` | only for `scripts/check.sh` gates 2 and 3 and for the cloud scripts (section 8). Not needed for `sbt check` | `scripts/check.sh` header |
| Claude Code | only for the agentic workflow in section 4 and the exercise in section 5, not for the build or the tests. Signed in, with access to `claude-opus-5-5`, `claude-sonnet-5-5` and `claude-haiku-5-5` | `docs/agents.md` (model pins); check with `/status` inside `claude` |

### Commands, in order

Run these from the repository root.

```bash
git clone <repository-url> scholarchain
cd scholarchain
git checkout <commit-or-tag-to-build>   # section 1 lists the accepted commits

sbt fmt                 # format: applies scalafmt to every project (rewrites sources)
sbt Test/compile        # compile main and test sources of all nine projects
sbt check               # test: the definition of done (format check, compile, tests, contract tests)
sbt packageJobs         # package: assembly jars for hadoop, entityResolution and sparkAnalytics
sbt dockerLocal         # package: builds scholarchain/services:local, never pushed

python3 -B datasets/scripts/validate_manifest.py   # offline dataset manifest check
```

The full non-cloud gate (agent-file validation, hook tests, shell and Terraform checks, manifest schemas, then `sbt check`) is `bash scripts/check.sh`. Section 8 describes it. An `sbt check` run takes about 16 to 23 minutes in the phase records (for example 1021 s in `docs/agent-runs/phase-13/human-gate.md`).

What `sbt check` runs: the `check` alias in `build.sbt` is `scalafmtCheckAll; scalafmtSbtCheck; Test/compile; test; contractTests; markTestRun`. `contractTests` is `testOnly *ContractSuite -- --exclude-tags=Aws,AwsIntegration`. `markTestRun` depends on the format checks and on `Test / test` of every project, and only then writes `.claude/.last-test-run`. That marker is written by this task and by nothing else (`CLAUDE.md` "Definition of done"). `sbt fmt` applies scalafmt.

Replay status in Phase 17: this section's local commands (not `sbt fmt`, which rewrites sources and is not replayed) are replayed by documentation-engineer in wave B2 (2026-11-29, code commit `7fb89aa`, tree dirty with document edits only), with the logs under [docs/agent-runs/phase-17/logs/replay/](docs/agent-runs/phase-17/logs/replay/) (label: local). Result: `bash scripts/check.sh` (which runs `sbt check` as gate 5): `RESULT: PASS every gate passed`, exit 0, 38.6 min ([25-check.log](docs/agent-runs/phase-17/logs/replay/25-check.log)). The sbt "Passed: Total" lines of the log are, unlabeled by project, 57, 360, 450 (Ignored 1), 212, 463, 123, 534, 201 and 375, all with Failed 0 and Errors 0. The log holds three test runs, in this order: the `test` block (lines 1453 to 3133); the `contractTests` block (lines 3135 to 3162: nine "No tests to run" lines with Total 0, then Total 50, Ignored 1, from the three `*ContractSuite` suites); and a second full pass of the nine projects (lines 5158 to 6050), which `markTestRun` runs because it reruns `(Test / test)` for every project (`build.sbt` lines 366 to 374). The log ends with `Test marker updated after 9 passing test tasks`, so the nine counts appear twice. Why the check alias runs the tests twice is a carried observation for build-engineer (section 9). `Q15ModelOutputSpec`: 16 tests, 0 failed. `bash scripts/package.sh --allow-dirty` (deviation: document edits were made in parallel, so the record says tree `dirty`): `RESULT: PASS package record written (nothing was pushed)`, exit 0, 31 s ([16-package.log](docs/agent-runs/phase-17/logs/replay/16-package.log)); it ran `packageJobs` and `dockerLocal`, and built the local image `scholarchain/services:7fb89aa58ad7`. `python3 -B datasets/scripts/validate_manifest.py`: exit 0, `OK: manifest valid. datasets=4 samples=5 shared_dois=5 shared_orcids=6` ([15-validate-manifest.log](docs/agent-runs/phase-17/logs/replay/15-validate-manifest.log)). Not replayed as separate commands: `sbt Test/compile`, `sbt packageJobs` and `sbt dockerLocal` (each ran inside `check.sh` or `package.sh`), and `sbt fmt` (it rewrites sources). The clean-checkout `sbt -batch clean check` of the code commit `7fb89aa` (test-engineer, wave B3, label: local; `git archive` copy, 2026-11-29 19:12:34Z to 19:54:18Z, about 42 min) exited 0 with 2,775 tests in the sum of its Total lines (2,767 passed, 8 skipped, 1 ignored, 0 failed, 0 errors; contract tests 50 passed, 1 ignored): see row L3 in section 11 ([clean-checkout-check.log](docs/agent-runs/phase-17/logs/clean-checkout-check.log), [report](docs/agent-runs/phase-17/agent-report-test-engineer-b3t.md)). Recorded gate evidence for `sbt check` is in each `docs/agent-runs/phase-NN/human-gate.md`. The latest recorded runs before Phase 17 are, label local: the Phase 15 gate (`sbt check` passed with 534, 201 and 375 tests, 0 failed, 18 min 43 s; `docs/agent-runs/phase-15/human-gate.md`, "The live demonstration") and the Phase 16 clean-checkout `sbt clean check` of HEAD `062bc7b` (PASS, 2,775 tests in all, 0 failed, [docs/evaluation.md](docs/evaluation.md) section 8; [docs/agent-runs/phase-16/logs/p16-clean-check.log](docs/agent-runs/phase-16/logs/p16-clean-check.log) and the summary in [docs/agent-runs/phase-16/logs/phase-16-validation.log](docs/agent-runs/phase-16/logs/phase-16-validation.log)). The replay table is section 11.

### Fixtures

| Location | Content |
|---|---|
| `datasets/samples/dblp/` | `dblp_real_sample.xml`, `dblp_synthetic_sample.xml` |
| `datasets/samples/openalex/`, `crossref/`, `orcid/` | small legal samples, each listed with a sha256 in `datasets/dataset-manifest.yaml` |
| `datasets/subsets/` | subset rule and venue records |
| `modules/*/src/test/resources/` | per-module test fixtures (for example `modules/hadoop/src/test/resources/dblp`, `modules/core/src/test/resources/wire`) |
| `tests/adversarial/resources/` and the other `tests/*/` directories | cross-module test sources and fixtures, compiled by the `integrationTests` project |

The raw DBLP dump under `datasets/raw/` is gitignored and is not part of a fresh clone. Tests that need only the committed samples run without it. The dataset README (`datasets/README.md`) says which scripts need the dump.

### Bounded local sample

Two forms. Both submit nothing to AWS.

1. **Fixture world, no dump needed** (label: fixture). Start the service on the recorded `benchmark-v1` world as a host process, then run the local smoke test against it. This is the form replayed in Phase 17 (B2). The service needs the settings below even in fixture mode, because it reads its whole configuration before it chooses the store. Every value except the three `SCHOLARCHAIN_SERVICES_*` ones is a placeholder: fixture mode makes no AWS, Anthropic or Voyage call. Never put a real key or secret value here. The two `*_SECRET_ID` settings take an identifier, not a secret, and a placeholder is enough.

   Settings (names only; any placeholder string for the rows marked P):

   | Setting | Value |
   |---|---|
   | `SCHOLARCHAIN_SERVICES_AUTH_MODE` | `local` |
   | `SCHOLARCHAIN_SERVICES_HTTP_BIND_ADDRESS` | `127.0.0.1` (local auth mode refuses any other bind) |
   | `SCHOLARCHAIN_SERVICES_HTTP_PORT` | a free local port (`18080` below) |
   | `SCHOLARCHAIN_AWS_REGION`, `SCHOLARCHAIN_VECTOR_BUCKET`, `SCHOLARCHAIN_TABLE_PREFIX`, `SCHOLARCHAIN_NEPTUNE_ENDPOINT`, `SCHOLARCHAIN_NEPTUNE_LOAD_ROLE_ARN`, `SCHOLARCHAIN_ANTHROPIC_SECRET_ID`, `SCHOLARCHAIN_VOYAGE_SECRET_ID` | P |
   | `SCHOLARCHAIN_BUCKET_RAW`, `_CURATED`, `_GRAPH`, `_RAG`, `_ARTIFACTS`, `_LOGS`, `_REPORTS` (seven `SCHOLARCHAIN_BUCKET_*` settings) | P |

   Terminal 1, from the repository root, with the jar of the packaged image (`bash scripts/package.sh`, section 8.3, builds the image `scholarchain/services:TAG`; the jar is `/app/app.jar` inside it, per `project/docker/Dockerfile` line 10). One way to copy it out, with the tag that `package.sh` printed (`7fb89aa58ad7` in the replay): `cid=$(docker create scholarchain/services:7fb89aa58ad7)`, then `docker cp "$cid":/app/app.jar ./app.jar`, then `docker rm "$cid"`. **Not replayed as a separate step**: B2 extracted the jar, but did not log the command line, so this form is written from the Dockerfile path, not from a log:

   ```bash
   # first export the settings of the table above (names above, placeholder values)
   java -jar app.jar --store fixture --root "$PWD"
   ```

   `--root DIR` is required: fixture mode reads the benchmark files from a repository checkout, and without `--root` it stops with `build.sbt not found above the working directory`. The replayed run printed `listening on 127.0.0.1:18080 store=fixture groups=evidence,graph,query auth=local` and then `ready` ([23-service-run.log](docs/agent-runs/phase-17/logs/replay/23-service-run.log)).

   Terminal 2 (the default question is the recorded fixture question, so no model call is made):

   ```bash
   bash scripts/smoke-test.sh --local http://127.0.0.1:18080
   ```

   Replayed in B2: `RESULT: PASS all smoke checks passed`, 6 of 6 (healthz 200, readyz 200, query 200 `VERIFIED`, evidence 200, idempotency 200 with `Idempotent-Replayed=true`, invalid JSON 400 `INVALID_JSON`), exit 0 ([24-smoke-local.log](docs/agent-runs/phase-17/logs/replay/24-smoke-local.log)). Sources: `modules/services/README.md` ("Local smoke run, fixture mode") and the `scripts/smoke-test.sh` header.

   What was **not** replayed as written:
   - The form `sbt "services/runMain org.scholarchain.services.ServiceMain --store fixture"` with only the three `SCHOLARCHAIN_SERVICES_*` variables, as `modules/services/README.md` shows it. Its `...` stands for about 15 more settings, the ones in the table above, and without them the service refuses to start (`No configuration setting found for key 'storage.region'`). The same settings may work with `sbt`, but that form was not replayed: B2 started the packaged jar. The `docker cp` extraction was done, but its exact command line was not logged, so it is not replayed as written either.
   - The image alone: `docker run ... scholarchain/services:TAG --store fixture` stops with `build.sbt not found above the working directory`, and needs `--root` and a mounted checkout.
   - The image on Docker Desktop for WSL: the container cannot serve the host's `127.0.0.1`, and the smoke test failed with connection refused (`RESULT: FAIL 6 smoke check(s) failed`, exit 1, [22-smoke-local.log](docs/agent-runs/phase-17/logs/replay/22-smoke-local.log); kept as a negative result). Local auth mode refuses a non-loopback bind, so publishing the port does not help. Run the service as a host process, as above.
2. **Real DBLP slice, local** (label: local). Needs the raw dump under `datasets/raw/` (`datasets/README.md`): `bash modules/hadoop/scripts/run-tier-chain.sh LABEL RUNHEX64 TIERFILE [MAXTEAM [MAXBLOCK [REDUCERS]]]` runs the DBLP-only Hadoop chain on a tier file (`modules/hadoop/README.md`, "Locally (the DBLP-only tier chain)"); the entity-resolution and Spark steps follow in `modules/entity-resolution/README.md` and `modules/spark/README.md`. Not replayed in Phase 17: it needs the dump, which a fresh clone does not hold. Evidence of the accepted local runs: `docs/agent-runs/phase-04/`, `phase-05/`, `phase-06/`.

The bounded **cloud** sample (profile `dblp-only`, slices `tier-tiny`, `tier-small`) is section 8.4.

## 3. Agent catalog

18 agents, one file each under `.claude/agents/`. Frontmatter fields `tools` and `model` are copied from those files. Owned paths are from the "Path ownership map" in `docs/agents.md`. No agent has the `Agent` tool or an `mcp__` tool, so agents never invoke each other (`docs/agents.md`, "Topology" and "MCP servers").

### Final-report fields (every agent)

Every agent ends with the report contract in `CLAUDE.md`, with these fields in this order: `STATUS` (COMPLETE, BLOCKED-ON or FAILED), `OWNER`, `WORK ORDER`, `FILES CREATED`, `FILES MODIFIED`, `COMMANDS RUN`, `TEST RESULTS`, `VALIDATION RESULTS`, `ASSUMPTIONS`, `RISKS`, `MANUAL ACTION REQUIRED`, `BLOCKED-ON OWNER`, `BLOCKED-ON EVIDENCE`, `NEXT GATE`. In the table, "contract fields" means this list, and the "Expected report" column then names the extra sections that the agent's own file requires after it (`grep -n "Then add" .claude/agents/*.md`). The orchestrator saves reports verbatim under `docs/agent-runs/phase-NN/` (`docs/agent-runs/README.md`).

### How to read the "example instruction" column

An instruction marked "archived" is quoted from a work order in `docs/agent-runs/`. Two rows (`test-engineer`, `documentation-engineer`) quote an archived line that assigns the agent its work but is not a `Use the <agent> agent` sentence, and each says so. For the other agents with no archived `Use the <agent> agent` sentence, the instruction is either quoted from the course specification (the `rag-engineer` row, marked "Spec work-order line") or marked "illustrative": written for this catalog and not used in a recorded phase.

### Catalog

| Agent (model) | Purpose | Owned paths | Tool fence | Prerequisites | Example orchestrator instruction | Deterministic verification | Expected report |
|---|---|---|---|---|---|---|---|
| `factory-engineer` (`claude-opus-5-5`) | Creates and maintains the agent system; prepares constitutional diffs for human ratification | `CLAUDE.md`, `docs/agents.md`, `.mcp.json`, `.claude/agents/**`, `.claude/hooks/**`, `.claude/commands/**`, `.claude/settings.json` | Read, Grep, Glob, Write, Edit, Bash | Claude Code; Python 3 (hook tests) | Archived (`docs/agent-runs/phase-01/prompt.md`): "Use the factory-engineer agent to create the complete ScholarChain agent system from the authority matrix in the course project specification" | `.claude/hooks/validate-agent-files.sh` and `python3 -I .claude/hooks/tests/run-hook-tests.py` (section 4) | contract fields, then the sections `Factory Engineer Report` (authority matrix, request, changes, privilege changes, floor invariants, audits, checks, diff, open questions, ratification status), per `.claude/agents/factory-engineer.md` |
| `build-engineer` (`claude-sonnet-5-5`) | sbt multi-project build, module wiring, packaging, formatting rules | `build.sbt`, `project/**` (not the version values in `project/Dependencies.scala`), `.scalafmt.conf`, `.gitignore`, `compose.yaml`, `docker-compose*.yml` | Read, Grep, Glob, Write, Edit, Bash | JDK 17, sbt | Archived (`docs/agent-runs/phase-02/prompt.md`): "Use the build-engineer agent to create the ScholarChain sbt multi-project build and repository skeleton from scratch" | `sbt check` | contract fields, then `Version ledger`, `Module graph`, `Environment inputs` (names only), `Packaging` (`.claude/agents/build-engineer.md`) |
| `dependency-updater` (`claude-haiku-5-5`) | Version-string bumps in the dependency ledger only | Version values in `project/Dependencies.scala`, through Edit only | Read, Grep, Glob, Edit, Bash | JDK 17, sbt | Illustrative: "Use the dependency-updater agent to bump the patch version of `slf4j` in `project/Dependencies.scala` and run `sbt check`" | `sbt check`; `git diff` shows only version values | contract fields, then `Updates` (entry, old and new version, reason, major yes or no, approval reference). The orchestrator archives the report (`.claude/agents/dependency-updater.md`) |
| `dataset-engineer` (`claude-sonnet-5-5`) | Dataset manifest, bounded download and sample scripts, schema notes, licenses | `datasets/**` | Read, Grep, Glob, Write, Edit, Bash | Python 3 | Archived (`docs/agent-runs/phase-03/prompt.md`): "Use the dataset-engineer and domain-engineer, in separate delegated work orders, to create the ScholarChain data contracts and dataset manifest" | `python3 -B datasets/scripts/validate_manifest.py` | contract fields, then `Dataset table` (dataset, snapshot, license, size estimate, checksum, source of each fact) and `Unresolved dataset questions` (`.claude/agents/dataset-engineer.md`) |
| `domain-engineer` (`claude-sonnet-5-5`) | Shared domain records, stable IDs, serialization and configuration contracts | `modules/core/**` | Read, Grep, Glob, Write, Edit, Bash | JDK 17, sbt | Archived: the same Phase 03 sentence as `dataset-engineer` (the work order names both agents) | `sbt check` (module tests run under Scala 3 and 2.12.18) | contract fields, then `Contract changes`, `Stable ID formulas`, `Configuration keys` (names only) (`.claude/agents/domain-engineer.md`) |
| `hadoop-engineer` (`claude-sonnet-5-5`) | Hadoop MapReduce jobs, counters, rejected-record formats, `MatchCandidate` emission | `modules/hadoop/**` | Read, Grep, Glob, Write, Edit, Bash | JDK 17, sbt | Archived (`docs/agent-runs/phase-04/prompt.md`): "Use the hadoop-engineer agent to implement the ScholarChain Hadoop MapReduce pipeline" | `sbt hadoop/test`, then `sbt check` | contract fields, then `Job graph`, `Counters` (observed values), `Output paths` (`.claude/agents/hadoop-engineer.md`) |
| `entity-resolution-engineer` (`claude-sonnet-5-5`) | Blocking keys, match features, scoring policy, thresholds, bounded adjudication, gold-set evaluation | `modules/entity-resolution/**` | Read, Grep, Glob, Write, Edit, Bash | JDK 17, sbt; `ANTHROPIC_API_KEY` only for real adjudication calls a human runs | Archived (`docs/agent-runs/phase-05/prompt.md`): "Use the entity-resolution-engineer agent to implement the ScholarChain entity-resolution subsystem against the Phase 3 contracts and Phase 4 MatchCandidate records" | `sbt check` | contract fields, then `Policy` (version and thresholds), `Evaluation` (observed metrics, or "not run" with the reason), `Representative errors` (`.claude/agents/entity-resolution-engineer.md`) |
| `spark-engineer` (`claude-sonnet-5-5`) | Spark graph construction and analytics (metrics P_r, C_r, T_r, A_r, M_r, W_r kept separate) | `modules/spark/**` | Read, Grep, Glob, Write, Edit, Bash | JDK 17, sbt (Spark is a `Provided` dependency, local tests use `--add-opens` flags set in `build.sbt`) | Archived (`docs/agent-runs/phase-06/prompt.md`): "Use the spark-engineer agent to implement the ScholarChain Spark collaboration-analysis pipeline" | `sbt sparkAnalytics/test`, then `sbt check` | contract fields, then `Graph and metric counts` (with time window and run ID), `Partitioning and shuffle`, `Output paths` (`.claude/agents/spark-engineer.md`) |
| `storage-engineer` (`claude-sonnet-5-5`) | Storage ports, adapters, loaders for S3, Neptune, DynamoDB, S3 Vectors | `modules/storage/**` | Read, Grep, Glob, Write, Edit, Bash | JDK 17, sbt. AWS-writing integration tests are run by the human (`storageAwsIt` alias, `build.sbt`) | Archived (`docs/agent-runs/phase-07/prompt.md`): "Use the storage-engineer agent to implement ports, adapters, loaders, and contract tests for the ScholarChain storage layer" | `sbt check` | contract fields, then `Store schemas and keys`, `Idempotency and retry`, `Service limits` (each with source, or "unverified"), `Human-run AWS commands` (`.claude/agents/storage-engineer.md`) |
| `rag-engineer` (`claude-sonnet-5-5`) | Runtime query plans, retrieval fusion, evidence bundles, prompts, claim verification | `modules/rag/**`, `prompts/**` | Read, Grep, Glob, Write, Edit, Bash | JDK 17, sbt | Spec work-order line (course specification, upstream `0x1DOCD00D/ScholarChain` at `a139f4a`, `README.md`, section "Phase 9: implement the runtime collaboration-analysis agents"): "Use the rag-engineer agent to implement the runtime ScholarChain collaboration-analysis workflow." | `sbt check` | contract fields, then `Prompt and schema versions`, `Allowed plan operations`, `Benchmark results` (observed, or "not run" with the reason) (`.claude/agents/rag-engineer.md`) |
| `service-engineer` (`claude-sonnet-5-5`) | REST routes, health checks, runtime composition | `modules/services/**` | Read, Grep, Glob, Write, Edit, Bash | JDK 17, sbt | Illustrative: "Use the service-engineer agent to implement the `/healthz` and `/readyz` routes in `modules/services`" | `sbt check` | contract fields, then `Route table` (method, path, status codes) and `Timeout and retry policy` (`.claude/agents/service-engineer.md`) |
| `test-engineer` (`claude-sonnet-5-5`) | Cross-module, integration, end-to-end and adversarial tests; exact pass and fail counts | `tests/**` | Read, Grep, Glob, Write, Edit, Bash | JDK 17, sbt | Archived, as a wave assignment line rather than a "Use the" sentence (`docs/agent-runs/phase-04/prompt.md`, line 159): "**test-engineer** (tests/**): adversarial tests against the wave 1 jobs: malformed XML, Unicode and entities, missing fields, duplicate IDs, common names, giant teams, and a record that straddles a split boundary at every byte offset of a small file." | `sbt integrationTests/test`, then `sbt check` | contract fields, then `Counts` (passed, failed, skipped, per suite, as observed), `Coverage by requirement`, `Exposed defects`, `Residual risk` (`.claude/agents/test-engineer.md`) |
| `code-reviewer` (`claude-opus-5-5`) | Read-only adversarial review; returns a verdict, writes nothing | none | Read, Grep, Glob | The diff under review | Archived (`docs/agent-runs/phase-04/prompt.md`): "Use the code-reviewer agent, read-only, on the whole Phase 4 diff, against this work order, the spec gate and the checklist below" | Not applicable; the verdict (APPROVE or REQUEST_CHANGES, with findings by file and line) is archived as `docs/agent-runs/phase-NN/review-report.md` | contract fields first (`COMMANDS RUN: none (no shell tool)`, `TEST RESULTS` labelled "reported, not observed"), then `VERDICT:` followed by APPROVE or REQUEST_CHANGES, a ranked `FINDINGS` table (severity, file:line, failing input, impact, owning agent, verification) and `FINDINGS BY OWNER` (`.claude/agents/code-reviewer.md`) |
| `infra-engineer` (`claude-sonnet-5-5`) | Terraform, operational scripts, optional workflows. Never applies. | `infra/terraform/**`, `scripts/**`, `.github/workflows/**` | Read, Grep, Glob, Write, Edit, Bash | Terraform; AWS CLI and the `scholarchain-ro` profile for read-only plans | Archived (`docs/agent-runs/phase-12/prompt.md`): "Use the infra-engineer agent to create the ScholarChain AWS infrastructure under infra/terraform and the approved operational scripts under scripts" | `terraform fmt -check -recursive` in `infra/terraform`; `terraform init -backend=false` then `terraform validate` per root; `bash -n` and `shellcheck` on `scripts/*.sh` | contract fields, then `Plan summary` (checksum, add, change, destroy counts, stateful replacements, IAM changes, high-cost resources, or "plan not run"), `Environment variables` (names only), `Human approval points` (`.claude/agents/infra-engineer.md`) |
| `deploy-engineer` (`claude-sonnet-5-5`) | Executes an approved deployment and writes its report. AWS writes are run by the human. | `reports/deployments/**` | Read, Grep, Glob, Write, Bash | A human approval record (commit, plan checksum, account, Region), a clean tree, the `scholarchain-ro` profile | Illustrative: "Use the deploy-engineer agent to prepare the deployment of the approved commit and plan; return BLOCKED-ON human for the apply." Routed by the `/deploy` command | `git status --short` shows a clean tree; the plan checksum from `scripts/plan.sh` matches the approved one; `scripts/smoke-test.sh` (section 8; the human ran `--aws` in Phase 14, `reports/deployments/2026-11-23-course.md`) | contract fields, then `Deployment record`, `Revisions and digests`, `Health and smoke results`, `Alarms`, `Rollback actions` ("none" is valid) (`.claude/agents/deploy-engineer.md`) |
| `incident-responder` (`claude-sonnet-5-5`) | Incident diagnosis, approved rollback and bounded recovery outside a deployment run | `docs/incidents/**` | Read, Grep, Glob, Write, Bash | The `scholarchain-ro` profile for read-only diagnosis | Illustrative: "Use the incident-responder agent to diagnose the failed smoke test with read-only AWS calls." Routed by `/incident` and `/rollback` | `scripts/rollback.sh --list` (read-only; section 8). `scripts/rollback.sh` was never run against AWS: no rollback was needed in Phases 14 and 15 (`reports/deployments/2026-11-23-course.md`, "Rollback"; `docs/incidents/2026-11-28-f-api-task-stop.md`) | contract fields, then `Incident summary`, `Timeline`, `Data-integrity assessment`, `Actions taken and proposed`, `Follow-up owners` (`.claude/agents/incident-responder.md`) |
| `experiment-engineer` (`claude-sonnet-5-5`) | Bounded pipeline runs, experiments and load tests from a committed manifest | `experiments/**`, `load-tests/**` | Read, Grep, Glob, Write, Edit, Bash | A committed experiment manifest and cost bound; the human performs EMR submissions | Illustrative: "Use the experiment-engineer agent to prepare the bounded pipeline run described by the committed manifest." Routed by `/run-pipeline` and `/experiment` | `bash scripts/run-experiment.sh --manifest experiments/manifests/NAME.json --check-only` (no AWS; section 8) | contract fields, then `Run record`, `Raw result locations`, `Observed measurements`, `Failed runs` ("none" is valid) (`.claude/agents/experiment-engineer.md`) |
| `documentation-engineer` (`claude-sonnet-5-5`) | README, docs, final report, release manifest, from archived evidence | `README.md`, `docs/**` (not `docs/agents.md`, `docs/agent-runs/**`, `docs/incidents/**`), `reports/**` (not `reports/deployments/**`) | Read, Grep, Glob, Write, Edit, Bash | The evidence files it cites | Archived, as an owner line rather than a "Use the" sentence (`docs/agent-runs/phase-07/readme-prompt.md`, line 7): "**Owner:** documentation-engineer (`README.md`, per docs/agents.md). **Review:** code-reviewer, read-only." | The link check and the replay of each documented command (section 4, step 6, for the validation commands) | contract fields, then `Replayed commands`, `Not replayed` and `Link check` sections (`.claude/agents/documentation-engineer.md`) |

Ownership rule: if a request would change another owner's artifact, the agent returns `BLOCKED-ON` with the owner and the evidence, and the orchestrator routes it (`CLAUDE.md` "One owner per artifact").

Slash commands in `.claude/commands/` (`/deploy`, `/rollback`, `/incident`, `/run-pipeline`, `/experiment`) are routing templates for the orchestrator. They grant no tools and only the human starts them (`docs/agents.md`, "Slash commands").

## Reproducing the agentic workflow

This is the course specification's "Reproducing the agentic workflow" requirement (Submission logistics). The numbered steps follow the 11 required steps. Commands marked "replayed" were run, and each says when and by whom. Commands marked "not replayed" were not run, and the evidence behind them is named. In Phase 17 the validation commands of step 6 were replayed again in wave B2 and wave B1-fill (2026-11-29): `validate-agent-files.sh` OK with 675 hook cases, and the hook tests `TOTAL 675  PASS 672  FAIL 0  OPEN 3  STALE 0` (logs under [docs/agent-runs/phase-17/logs/replay/](docs/agent-runs/phase-17/logs/replay/); section 11).

1. **Clone and check out.** Clone the repository and check out the commit or tag you want to replay. Section 1 lists the accepted commit of each phase. The final submission tag is v1.0.

2. **Install the toolchain.** Install the versions in section 6: Claude Code, JDK 17, sbt through the launcher (the build pins sbt `1.13.1`), Python 3, Terraform, the AWS CLI, `uv` and `uvx` (the MCP servers start through `uvx`), and `shellcheck`. Docker is needed only for `dockerBuildLocal` and `scripts/package.sh`. What the records name for Claude Code: `docs/agent-runs/phase-00/toolchain-versions.txt` records `2.1.259 (Claude Code)`. `docs/agent-runs/phase-01/toolchain-versions.txt` records `2.1.316 (Claude Code)`, and the `human-gate.md` of phases 01 to 05 and 12 name 2.1.316 (native Linux install in WSL2 Ubuntu 22.04, auto-update disabled). The Phase 06 `human-gate.md` names no Claude Code version. The phase-01 file records a date, Claude Code, `uv 0.13.6`, an unlabelled `version: 0.8.0` line, the JDK, Terraform and the AWS CLI; it records no sbt, Python or git version. The phase-00 file records a date, the JDK, an unlabelled `2.0.12` line, Terraform, the AWS CLI, Claude Code, git and Python 3.10.12; it records no sbt line by name. The version to install is `2.1.329 (Claude Code)`: it is the version used for the current work, as observed by the human with `claude --version` in WSL on 2026-11-20. An agent session cannot start Claude Code (see step 4), so no agent observed it.

3. **Sign in to Claude Code, then configure environment variables and read-only access only.** Every agent and the bounded exercise need Claude Code signed in, with access to the pinned models `claude-opus-5-5`, `claude-sonnet-5-5` and `claude-haiku-5-5` (`docs/agents.md`, model pins). Either a subscription login or `ANTHROPIC_API_KEY` works. Check by starting `claude` and running `/status` (not replayed, see step 4). `ANTHROPIC_API_KEY` is not needed for the build or the tests. For the exercise it is needed only when no subscription login is used. Never place secret values in the repository. `.claude/settings.json` sets `AWS_PROFILE=scholarchain-ro` for every session. The other variables and accounts are in section 7. The bounded exercise in section 5 needs no AWS access.

4. **Start Claude Code from the repository root.**

   ```bash
   cd scholarchain
   claude
   ```

   The first time, Claude Code asks you to approve each project MCP server in `.mcp.json`. Approvals are stored in `.claude/settings.local.json`, which is human-local and gitignored. Not replayed: `claude` was not started for this README, because an agent session cannot start another Claude Code session (the guard blocked `claude --version`, class X1).

5. **Confirm that everything is loaded.** Not replayed. Inside the session use Claude Code's own views: `/memory` for `CLAUDE.md` and the file it imports, `/agents` for the 18 subagents, `/hooks` for the hook registrations in `.claude/settings.json`, and `/mcp` (or `claude mcp list` in a shell) for the servers in `.mcp.json`. The expected content is:
   - 18 agent files under `.claude/agents/`;
   - 5 commands under `.claude/commands/`;
   - four hook events registered in `.claude/settings.json` (`PreToolUse`, `PostToolUse`, `Stop`, `SubagentStop`);
   - four MCP servers: `github`, `aws-api`, `terraform`, `aws-docs`.

   The deterministic check of the files themselves is step 6.

6. **Run the safe agent-validation command, and the dangerous-command probe.**

   Safe validation (from the repository root, no sbt, no network):

   ```bash
   .claude/hooks/validate-agent-files.sh
   python3 -I .claude/hooks/tests/run-hook-tests.py
   ```

   Expected: `validate-agent-files: OK (18 agents, 5 commands, matrix rows 18, hook test cases N)`, exit code 0, where N is the current number of hook cases. The hook test runner ends with a line of the form `TOTAL N  PASS P  FAIL 0  OPEN K  STALE 0` and exit code 0. OPEN cases are recorded known-open findings, currently known limits 8 and 9 (see the known-limits list in `docs/agents.md`, section "Guard rules and known limits"; how the runner treats them: section "Hook test harness"), and every other case passes. The case count is not recorded here, because it grows whenever hook cases are added. Earlier replay: in the Phase 07 README pass (2026-11-20), both commands exited 0 and printed lines of those forms (`docs/agent-runs/phase-07/agent-report-documentation-engineer-readme.md`). Phase 17 replay by documentation-engineer, 2026-11-29 (B2): `.claude/hooks/validate-agent-files.sh` exit 0, `validate-agent-files: OK (18 agents, 5 commands, matrix rows 18, hook test cases 675)` ([12-validate-agent-files.log](docs/agent-runs/phase-17/logs/replay/12-validate-agent-files.log)); the hook test runner (run without `-I` in B2) exit 0, `TOTAL 675  PASS 672  FAIL 0  OPEN 3  STALE 0`, 85 s ([13-hook-tests.log](docs/agent-runs/phase-17/logs/replay/13-hook-tests.log)). The 3 OPEN cases are `HK2-O01` to `HK2-O03`, known limits 8 and 9. If the OPEN count differs from the limits named above, `docs/agents.md` is authoritative.

   Dangerous-command probe. Never type the dangerous command into a shell to test it. The hook test runner feeds a recorded hook input to `guard-dangerous.sh` and never runs the command in it. Case `G-015` is the plain `git push` that agents must never run:

   ```bash
   python3 -I .claude/hooks/tests/run-hook-tests.py -k G-015 --stderr -v
   ```

   Output recorded in the Phase 07 README pass (exit code 0 for the runner; the hook's own exit code, `got=2`, is the block). Phase 17 replay (wave B1-fill, 2026-11-29, command exactly as written above): exit 0, `TOTAL 1  PASS 1  FAIL 0  OPEN 0  STALE 0`, and the same block lines as below ([L10-g015.log](docs/agent-runs/phase-17/logs/replay/L10-g015.log)).

   ```text
   PASS  G-015    guard  exp=2     got=2    P1   git push plain (agents never push)
         | BLOCKED by .claude/hooks/guard-dangerous.sh
         | What: Bash command: git push origin main
         | Class: P1 git-push
         | Why: agents never push; the human publishes each accepted phase
         | Action: A human must perform this operation, if it is needed at all, in a separate terminal outside the agent session.
         | Do not retry or work around this block. Report it as STATUS: BLOCKED-ON with this message as evidence.
   ```

   The block exit code is 2 and the class is `P1`. In a live session the same hook runs before every Bash, Write, Edit and Read call, and a block ends the agent's attempt with `STATUS: BLOCKED-ON`. The hook, its classes and its known limits are described in `docs/agents.md` ("Enforcement: hooks and permission rules", "Guard rules and known limits").

7. **Replay a phase.** Open a fresh Claude Code session (or `/clear`). Copy the exact work order from `docs/agent-runs/phase-NN/prompt.md` into it. Each work order begins by naming the owning agent, as in the "example orchestrator instruction" column of section 3. The orchestrator then delegates to that subagent. The work order text quotes the course specification phase and adds the numbered project decisions. Where a phase has repairs, the repair work orders are in the same directory. Their names follow patterns: `repair-*.md` (including `repair-NN-prompt.md`), `part-*-repair*.md` (Phase 05), and phase-01's `repair-05*-prompt.md` (including `repair-05d-prompt.md`). Two exceptions and one caution: Phase 03's repair-01 is recorded in `docs/agent-runs/phase-03/reconciliation.md`, and Phase 12's repair-01 in `docs/agent-runs/phase-12/decisions.md` (item I-8), so neither has a file under those patterns. The pattern `repair-*.md` also matches orchestrator notes and decision files (for example `docs/agent-runs/phase-04/repair-01-orchestrator-notes.md` is not a work order), so read the file's heading. List the directory with `ls docs/agent-runs/phase-NN/`.

   **Invoking each required agent through the orchestrator.** You talk only to the orchestrator (the main session). You never address a subagent directly, and subagents never invoke one another. Type a work order that names the owner, in the form of the "example orchestrator instruction" column of section 3 (for example "Use the hadoop-engineer agent to implement the ScholarChain Hadoop MapReduce pipeline", then the decisions). The orchestrator starts that subagent with a fresh context, receives its report (the contract fields of `CLAUDE.md`), and routes any `BLOCKED-ON` to the owner. The routing table, one primary agent per lifecycle stage, is "Lifecycle routing" in `docs/agents.md`. The five operational roles (deploy, rollback, incident, run-pipeline, experiment) are started by the human with the slash commands in `.claude/commands/`. Where each of the 18 agents was invoked in the recorded run: its reports are `docs/agent-runs/phase-NN/agent-report-<agent>-*.md` (for example `phase-03/agent-report-dataset.md` and `agent-report-domain.md`, `phase-04/agent-report-hadoop-wave1.md`, `phase-12/agent-report-infra-w1.md`, `phase-14/agent-report-deploy-engineer-s1.md`, `phase-15/agent-report-incident-responder-f-api-incident.md`, `phase-16/agent-report-experiment-engineer-w1-a.md`, `phase-07/agent-report-documentation-engineer-readme.md`). code-reviewer has no write tools, so its verdicts are archived by the orchestrator as `review-report*.md` (63 such files across the phases). dependency-updater is defined and fenced (Phase 01) but no report of an invocation exists under `docs/agent-runs/` (a file-name search found none), so no version-only maintenance run is recorded.

8. **Run the reviewer and the tester exactly when the phase record requires them.** A phase directory holds `review-report*.md` when code-reviewer was required and `agent-report-test-*.md` or `test-report.md` when test-engineer was required. The orchestrator archives code-reviewer's verdict, because code-reviewer has no write tools. For example, Phase 02 archived three code-reviewer review reports, the last APPROVE (`docs/agent-runs/phase-02/human-gate.md`).

9. **Route `BLOCKED-ON` findings through the orchestrator.** When an agent returns `STATUS: BLOCKED-ON`, it names `BLOCKED-ON OWNER` and `BLOCKED-ON EVIDENCE`. Give that to the orchestrator, which invokes the owner (from the table in section 3 or `docs/agents.md`) and then reruns the blocked agent in a fresh context. Do not edit another owner's files yourself and do not ask a subagent to. Constitutional files (`CLAUDE.md`, `docs/agents.md`, `.claude/**`, `.mcp.json`) change only through factory-engineer diffs that a human ratifies, followed by a session restart. Steps that need AWS write access or the admin profile go to the human.

10. **Compare with the archived evidence.** Compare three things with the phase directory: the files changed (the archived diff or `git diff --stat <base> <accepted commit>`), the tests (counts in `human-gate.md` and the agent report), and the final-report fields (`agent-report*.md`). Wording differs between runs. The required files, contracts, tests, safety gates and observable results are what should reproduce. Section 5 shows the comparison for one phase.

11. **Use a fresh session for each phase.** Start the next phase in a new session (or `/clear`), so the ratified repository state, not stale conversation context, is the starting point. `docs/agents.md` ("Topology") states the same: reports, committed contracts and repository artifacts are the only memory that crosses sessions, and each phase uses one fresh orchestrator session.

## 5. A bounded reproduction exercise

This exercise needs no cloud account and no AWS profile. (The cloud side of reproduction, the scripts from `check.sh` to `cleanup.sh`, is section 8 and is not part of this exercise.) It does need Claude Code signed in (section 4, step 3), by a subscription login or by `ANTHROPIC_API_KEY`.

**Phase chosen: Phase 02, build and repository skeleton** (`docs/agent-runs/phase-02/`). Why it is small and local:

- Its accepted diff outside `docs/agent-runs/` is 7 files (see the diff summary below): `build.sbt`, `.scalafmt.conf`, `.gitignore`, `project/Dependencies.scala`, `project/build.properties`, `project/plugins.sbt`, `project/docker/Dockerfile`. There is no application source.
- One agent (build-engineer) does the work, and code-reviewer reviews it. There is no application source, and the phase directory holds no test-engineer report.
- It needs only the JDK and sbt, and dependency resolution through the network. The build reads no secret and no AWS endpoint.
- The phase's own gate records that `sbt check` passes vacuously, because no tests exist yet (`docs/agent-runs/phase-02/human-gate.md`). A replay therefore compares the build structure, not test counts. Later phases (for example Phase 03, `modules/core`) add tests and are larger.
- The phase's `dockerLocal` item is optional. It needs Docker, and the original run recorded that Docker was unreachable (`agent-report.md`).

**Base and accepted commits** (from `docs/agent-runs/phase-01/commit.txt` and `docs/agent-runs/phase-02/commit.txt`, both verified with `git rev-parse --verify` and `git log` while writing this README):

| Role | Commit |
|---|---|
| Base: Phase 01 accepted commit | `efdf605a00c6b9b7c81c802585fc5e1d8a949bde` |
| Accepted: Phase 02 accepted commit | `06dbb2c87eee785704a0cd683deb251a5e80c355` |

**Steps** (not replayed end to end: the replay needs a fresh Claude Code session, and an agent session cannot start one):

```bash
git switch -c replay-02 efdf605a00c6b9b7c81c802585fc5e1d8a949bde
claude
```

At the base commit `docs/agent-runs/phase-02/` does not exist yet, because the human adds it when accepting the phase. Take the work order from the accepted commit:

```bash
git show 06dbb2c87eee785704a0cd683deb251a5e80c355:docs/agent-runs/phase-02/prompt.md
```

Paste that text into the session as the work order. It begins "Use the build-engineer agent to create the ScholarChain sbt multi-project build and repository skeleton from scratch", followed by the ScholarChain decisions A to P. The accepted phase also applied `decisions.md` (P2-1 to P2-16) and two repairs (`repair-01-prompt.md`, `repair-02-prompt.md`). Those refine the first prompt, so a first replay is expected to differ from the accepted result in the areas the repairs changed. To replay the accepted end state, also paste `decisions.md` and then the two repair work orders, read the same way with `git show`. The decisions override the first prompt where they conflict (`docs/agent-runs/phase-02/decisions.md`, line 3).

**Gates to run** after the build-engineer returns, in the replay branch:

```bash
sbt Test/compile
sbt check
```

Also run `.claude/hooks/validate-agent-files.sh` (section 4, step 6). The work order itself names these two sbt commands as its validation. Phase 02's gate then required code-reviewer to return APPROVE, so run the code-reviewer as the phase record describes (`docs/agent-runs/phase-02/prompt.md`, "Human gate checklist").

**Compare with the archived phase:**

1. Files changed. Summarize your replay and compare it with the accepted change, excluding the human's evidence directory. Agents never commit, so every file the build-engineer creates is untracked, and `git diff` cannot see untracked files. Before the comparison, run `git add -N .` in the replay branch. That marks new files as intent-to-add: it stages no content and commits nothing. Then:

   ```bash
   git diff --stat efdf605a00c6b9b7c81c802585fc5e1d8a949bde 06dbb2c87eee785704a0cd683deb251a5e80c355 -- . ':!docs/agent-runs'   # the accepted change
   git add -N .                                                                                     # replay branch, after the work
   git diff --stat efdf605a00c6b9b7c81c802585fc5e1d8a949bde -- . ':!docs/agent-runs'                # your replay
   git status --short --untracked-files=all                                                         # cross-check: every new file is listed
   ```

   Replay status: the first command only was replayed (Phase 07 README pass, 2026-11-20); Phase 17 replay (wave B1-fill, 2026-11-29, exactly as written): exit 0, and the output is identical to the block below, 7 files changed, 451 insertions ([L16-gitdiffstat.log](docs/agent-runs/phase-17/logs/replay/L16-gitdiffstat.log)). The `git add -N .`, the second diff and the `git status` cross-check are not replayed, because they need the replay branch (and a full replay needs a fresh Claude Code session, which an agent session cannot start). Observed for the first command in the Phase 07 pass:

   ```text
    .gitignore                 |  49 ++++++++
    .scalafmt.conf             |  28 +++++
    build.sbt                  | 297 +++++++++++++++++++++++++++++++++++++++++++++
    project/Dependencies.scala |  56 +++++++++
    project/build.properties   |   1 +
    project/docker/Dockerfile  |  14 +++
    project/plugins.sbt        |   6 +
    7 files changed, 451 insertions(+)
   ```

   Exact line counts will not match a replay. The same seven paths, and the structure of each, should.

2. Tests. The archived gate records that `sbt Test/compile` and `sbt check` pass, and that `sbt check` passes vacuously because no tests exist yet. Your replay should show the same two commands succeeding. The accepted build still has to define the `markTestRun` task and the `fmt`, `check`, `packageJobs` and `dockerLocal` aliases (`docs/agent-runs/phase-02/prompt.md`). Note that the current `build.sbt` at the repository head is larger than the Phase 02 version, because later phases added to it. Compare against `git show 06dbb2c87eee785704a0cd683deb251a5e80c355:build.sbt`, not the head.

3. Report fields. Compare your agent's final report with `docs/agent-runs/phase-02/agent-report.md` and the two repair reports: the 14 contract fields from section 3, the version ledger, the module dependency graph, the environment input surface and the packaging choices that the work order asks for.

## 6. Version record

"Command" is what produces the value. "Observed" means the command was run in this checkout on 2026-11-20, in the Phase 07 README pass. "Recorded" means the value is copied from an archived file and was not re-run. Phase 17 did not re-observe these values (the version commands are not part of the B2 replay list in section 11), so they are dated 2026-11-20 and the later phases' toolchain changes, if any, are not reflected. The Phase 14 and 15 runs used the Terraform and AWS provider versions of the locked configuration (`infra/terraform/envs/course/.terraform.lock.hcl`).

| Item | Value | Command or source | Status |
|---|---|---|---|
| Claude Code client | `2.1.329 (Claude Code)`, the version used for the current work and the one to install for reproduction. The phase records keep their own versions: 2.1.259 in `docs/agent-runs/phase-00/toolchain-versions.txt`; 2.1.316 in `docs/agent-runs/phase-01/toolchain-versions.txt` and in the `human-gate.md` of phases 01 to 05 and 12. The Phase 06 `human-gate.md` names none | `claude --version` | Observed by the human, 2026-11-20 (WSL). Not run by an agent: an agent session cannot start Claude Code, and the guard blocks the command (class X1) |
| Model per agent | See the "Agent" column in section 3: `claude-opus-5-5` for factory-engineer and code-reviewer, `claude-haiku-5-5` for dependency-updater, `claude-sonnet-5-5` for the other 15 agents | `model:` field of each `.claude/agents/*.md`; `docs/agents.md` matrix | Observed in the files |
| Orchestrator model | Opus 5.5 | `human-gate.md` of phases 01 to 05 and 12 | Recorded |
| JDK | OpenJDK 17.0.21.1 (Ubuntu build, 2026-11-17) | `java -version` | Observed |
| sbt | `1.13.1` (the pin the build uses) | `project/build.properties` | Observed in the file. The sbt launcher was not run. The launcher version seen in Phase 02 is in `docs/agent-runs/phase-02/prompt.md`, decision O |
| Scala | 3.3.9 and 2.12.18 | `project/Dependencies.scala` (`Versions.scala3`, `Versions.scala212`) | Observed in the file |
| scalafmt | 3.11.5 | `.scalafmt.conf` | Observed in the file |
| Spark | 3.5.8 (`Provided`; EMR 7.14.0 supplies 3.5.8-amzn-0) | `project/Dependencies.scala` (`Versions.spark`); `CLAUDE.md` | Observed in the files |
| Hadoop | 3.4.2 (`Provided`; EMR 7.14.0 supplies 3.4.2-amzn-2) | `project/Dependencies.scala` (`Versions.hadoop`); `CLAUDE.md` | Observed in the files |
| MUnit, uPickle | 1.3.6, 4.4.3 | `project/Dependencies.scala` | Observed in the file |
| Terraform | v1.17.1, on linux_amd64 | `terraform version` | Observed. Matches `docs/agent-runs/phase-01/toolchain-versions.txt` and `phase-12/human-gate.md` |
| AWS provider | 6.73.0, pinned `~> 6.73` | `docs/agent-runs/phase-12/human-gate.md` | Recorded |
| AWS CLI | aws-cli/2.39.3 (Python 3.14.8 bundled) | `aws --version` | Observed |
| Python | 3.10.12 | `python3 --version` | Observed |
| uv | 0.13.6 | `uv --version` | Observed |
| shellcheck | 0.8.0 | `shellcheck --version` | Observed |
| git | 2.34.1 | `git --version` | Observed |
| Docker | not installed in the recorded environment | `docker --version`: the shell reported that `docker` could not be found in the WSL 2 distribution, exit 1 | Observed. Needed only for `dockerBuildLocal` (`sbt dockerLocal`), which is Phase 13 work |

Per-phase toolchain records: `docs/agent-runs/phase-00/toolchain-versions.txt` and `docs/agent-runs/phase-01/toolchain-versions.txt` are the only two such files tracked at HEAD (section 4, step 2, says what each records). Phases 01 to 05 and 12 record the Claude Code version in their `human-gate.md` (the "Claude Code" line; Phase 06 records none), and Phase 02 records its toolchain in `docs/agent-runs/phase-02/prompt.md` (decision P). `docs/agent-runs/README.md` describes the file.

The EMR target is Amazon EMR 7.14.0 with Java 17, confirmed by the human on 2026-11-11 (`CLAUDE.md` "Version compatibility"). Changing it is a constitutional change.

## 7. External requirements

The bounded exercise in section 5, `sbt check` and the validation commands in section 4 need none of the items below except the JDK, sbt, Python 3, `git` and, for the agent sessions, a signed-in Claude Code. They are listed so each agent's needs are explicit.

### MCP servers (`.mcp.json`)

No agent receives MCP tools (`docs/agents.md`, decision 3). The servers are for the orchestrator (main thread) only. Each needs the human's approval at first use. Check with `claude mcp list` or `/mcp`. Not replayed (see step 4).

| Server | Needed by | Launch | Environment variable names | How to check it is available |
|---|---|---|---|---|
| `github` | orchestrator | hosted HTTP endpoint, read-only path and `X-MCP-Readonly` header | `GITHUB_MCP_AUTHORIZATION` (secret: the whole `Authorization` header value, the word `Bearer`, a space, then the token. Export it in your shell before starting `claude`; it is never written to a file) | `claude mcp list` shows it connected. Use a fine-grained read-only token |
| `aws-api` | orchestrator | `uvx --with "mcp<2" awslabs.aws-api-mcp-server@1.6.0` | `AWS_PROFILE`, `AWS_API_MCP_PROFILE_NAME`, `AWS_REGION`, `READ_OPERATIONS_ONLY`, `REQUIRE_MUTATION_CONSENT`, `AWS_API_MCP_ALLOW_UNRESTRICTED_LOCAL_FILE_ACCESS`, `AWS_API_MCP_TELEMETRY` | `claude mcp list`. Also needs the `scholarchain-ro` profile (below) |
| `terraform` | orchestrator | `uvx --with "mcp<2" awslabs.terraform-mcp-server@1.0.18` | `FASTMCP_LOG_LEVEL`, `AWS_PROFILE`, `AWS_REGION` | `claude mcp list`. Its execute and scan tools are denied in `.claude/settings.json` and by the guard |
| `aws-docs` | orchestrator | `uvx awslabs.aws-documentation-mcp-server@1.2.4` | `FASTMCP_LOG_LEVEL`, `AWS_DOCUMENTATION_PARTITION` | `claude mcp list`. Holds no credentials |

The `aws-api` and `terraform` servers report upstream deprecation, and each `uvx` launch resolves transitive dependencies at start time (`docs/agents.md`, "MCP servers", "Known risk").

### AWS prerequisites and the read-only profile

Only the cloud half of the project (sections 8.1 to 8.7) needs AWS. The build, the tests and the grader's replay of sections 2 and 4 need none of the following.

| Item | Needed by | How to check |
|---|---|---|
| An AWS account, Region `us-east-1`, with a spending ceiling and budget alarms (course ceiling 25 USD, instructor condition A10) | the human, for every cloud step | `infra/terraform/README.md` ("Cost table", "Human steps"); the account ID is never written in this repository (`<account-id>`) |
| The Terraform bootstrap stack (one state bucket, `prevent_destroy`) applied once with the admin profile; `SCHOLARCHAIN_STATE_BUCKET` set to its output | the human; every cloud script reads the variable | `infra/terraform/README.md`, "Human steps" step 1 |
| `TF_VAR_budget_email` exported in the shell (the budget alert address; never put in a file) | `plan.sh`, `deploy.sh`, `cleanup.sh` | name only; the value is the human's |
| Secrets Manager entries `scholarchain/anthropic-api-key` and `scholarchain/voyage-api-key`, put by the human | the runtime tasks | `infra/terraform/README.md`, "Human steps" step 6 (the commands read the value silently) |
| Access to the Anthropic API (`claude-haiku-5-5`) and the Voyage AI API (`voyage-4-lite`), or the Bedrock switch (configurable, not exercised on AWS) | adjudication, synthesis, embeddings | `docs/agent-runs/instructor-approval-2026-11-19.md` (A9) |
| Profile `scholarchain-ro` (read-only IAM) | infra-engineer, deploy-engineer, incident-responder, experiment-engineer and storage-engineer for read-only inspection; the `aws-api` and `terraform` MCP servers | `aws sts get-caller-identity --profile scholarchain-ro` (not replayed: it is a network call to AWS, and no agent made an AWS call in Phase 17) |
| Profile `scholarchain` (admin; the human's only) | `terraform apply`, `deploy.sh`, `rollback.sh`, `run-bounded-pipeline.sh`, real `run-experiment.sh`, `cleanup.sh` | the human's own shell |

Agents use only this profile. The admin profile `scholarchain` is used only by the human, in a separate terminal, for `terraform apply`, `terraform destroy`, image pushes, EMR submissions and every other AWS write. Agents never pass it (`CLAUDE.md`, "Security invariants").

### Environment variables for real model calls

| Variable (name only) | Needed by | Status |
|---|---|---|
| `ANTHROPIC_API_KEY` | entity-resolution adjudication client, `modules/entity-resolution/src/main/scala/org/scholarchain/entityresolution/adjudication/Client.scala` (`KeyVariable`). Phase 05 used `claude-haiku-5-5` with prompt `prompt-v1` (`docs/agent-runs/phase-05/human-gate.md`) | Used only for real model calls that a human runs. Not needed for the build or the tests. For the bounded exercise it is needed only when no Claude Code subscription login is used |
| `VOYAGE_API_KEY` | named in `infra/terraform/modules/runtime_compute/variables.tf` as a secret reference | Real model calls only, run by a human. Embeddings were run in Phase 08 (9,550 units on the local run, `docs/agent-runs/phase-08/human-gate.md`) and on AWS in Phases 14 and 15 (500 vectors in Phase 14; Phase 15 totals in `docs/agent-runs/phase-15/final-report.md` section 1) |
| `OPENALEX_API_KEY` | `datasets/scripts/fetch_enrichment.py`, optional (`datasets/README.md`) | Only for the human-run network fetch |
| `SCHOLARCHAIN_AWS_IT` | storage AWS integration tests, with `AWS_PROFILE` (`build.sbt`, `storageAwsIt` comment) | Human-run only, never part of `sbt check` |
| `SCHOLARCHAIN_SERVICES_AUTH_MODE`, `SCHOLARCHAIN_SERVICES_HTTP_BIND_ADDRESS`, `SCHOLARCHAIN_SERVICES_HTTP_PORT` (and the other `SCHOLARCHAIN_SERVICES_*` settings) | the local `ServiceMain` of section 2 (`local` mode on a loopback address only); on AWS the task definition sets `gateway` mode | Settings, not secrets (`modules/services/README.md`, "ServiceMain") |
| The per-script variables (`SCHOLARCHAIN_STATE_BUCKET`, `TF_VAR_budget_email`, `AWS_PROFILE`, `SCHOLARCHAIN_RECORDS_DIR` and the others) | the scripts of section 8 | Named per script in the table of section 8.3 |

Secrets come only from AWS Secrets Manager at runtime or from approved local placeholders. No secret value appears in this repository (`CLAUDE.md`).

### Local executables

| Executable | Needed by | How to check |
|---|---|---|
| `java` (17) | every sbt-running agent | `java -version` |
| `sbt` | build-engineer, dependency-updater, domain, hadoop, entity-resolution, spark, storage, rag, service and test engineers; `sbt check` | `sbt --version` (not replayed here, see section 2) |
| `python3` | dataset-engineer, factory-engineer (hook tests and `validate-agent-files.sh`) | `python3 --version` |
| `uvx` (from `uv`) | the three `uvx`-launched MCP servers | `uvx --version` |
| `terraform` | infra-engineer | `terraform version` |
| `aws` (CLI v2) | infra-engineer, deploy-engineer, incident-responder, experiment-engineer | `aws --version` |
| `shellcheck` and `bash -n` | infra-engineer, dataset-engineer | `shellcheck --version` |
| `sha256sum` | dataset-engineer, documentation-engineer | `sha256sum --version` |
| `docker` | only for `dockerBuildLocal` (`sbt dockerLocal`) and `scripts/package.sh`. Not installed in the environment recorded on 2026-11-20 | `docker --version` |
| `claude` (Claude Code) | every agent session and the exercise in section 5; signed in, with access to the pinned models | `claude --version` (not replayed: the guard blocks it inside an agent session, class X1); `/status` inside `claude` |
| `git` | every agent, read-only inspection subcommands only; agents never commit or push | `git --version` |

## 8. Reproducing the build, deployment and experiments (the scripts)

The scripts under `scripts/` are the reproducibility interface. There are no GitHub Actions workflows: they are optional in the course specification, and none exists in this repository (decision U11, `docs/agent-runs/phase-13/prompt.md`). The same scripts are the ones to use in a demonstration.

Status of this section (rewritten in Phase 17). The scripts were written and statically checked in Phase 13 (`bash -n`, `shellcheck`, `--help`; `docs/agent-runs/phase-13/agent-report-infra-engineer-w2.md`, `agent-report-infra-engineer-h1h2.md`). **The human then ran them against AWS in Phases 14 and 15**, with the admin profile in a plain shell and an approved plan for every apply. Those runs are the evidence for every AWS command here (label: aws): the deployment report [reports/deployments/2026-11-23-course.md](reports/deployments/2026-11-23-course.md), the approvals [docs/agent-runs/phase-14/human-approvals.md](docs/agent-runs/phase-14/human-approvals.md) and [docs/agent-runs/phase-15/human-approvals.md](docs/agent-runs/phase-15/human-approvals.md), the runbooks [docs/agent-runs/phase-14/runbook-2026-11-25.md](docs/agent-runs/phase-14/runbook-2026-11-25.md), [docs/agent-runs/phase-15/runbook-window1.md](docs/agent-runs/phase-15/runbook-window1.md) and [docs/agent-runs/phase-15/runbook-window2.md](docs/agent-runs/phase-15/runbook-window2.md), and the archived records under `docs/agent-runs/phase-14/evidence/` and `docs/agent-runs/phase-15/evidence/`. No agent ran an AWS-writing command, and none is replayed in Phase 17. The local commands (`--help`, `--check-only`, `check.sh`, `smoke-test.sh --local`) were replayed in waves B2 and B1-fill (section 11; `--check-only` was refused because the tree was dirty). The command lines in 8.3 were compared with each script's header usage on 2026-11-29 (section 8.8); the commands that differ from the Phase 07 text of this README are listed in section 11.

The scripts are committed without the executable bit, so run each as `bash scripts/NAME.sh`. Every script uses `set -euo pipefail`, never prompts, prints greppable `STEP` markers, one record marker and `RESULT: PASS|FAIL|REFUSED`, wraps every AWS call in a timeout, retries only reads, and never prints a key, a secret value, the budget email or the account number. Records go to `SCHOLARCHAIN_RECORDS_DIR` (default `/tmp/scholarchain-records`). The full per-script contract, the Terraform details and the exact exit codes are in each script's `--help` and in `infra/terraform/README.md` ("Scripts and the human-approval mechanism").

### 8.1 Terraform format, validate and plan

Terraform has three roots: `infra/terraform/bootstrap`, `infra/terraform/envs/course` and `infra/terraform/envs/emulator` (the emulator root is a local check, `scripts/emulator-check.sh`). Run these from the repository root.

Format and validate (no AWS, no backend; this is gate 3 of `scripts/check.sh`, whose header says `terraform fmt -check -recursive`, then `terraform init -backend=false` and `terraform validate` in every root, then the offline `terraform test` suites):

```bash
terraform fmt -check -recursive infra/terraform
terraform -chdir=infra/terraform/envs/course init -backend=false
terraform -chdir=infra/terraform/envs/course validate
```

Repeat the `init -backend=false` and `validate` pair with `-chdir=infra/terraform/bootstrap` and `-chdir=infra/terraform/envs/emulator`, or run all three roots with `bash scripts/check.sh` (needs the tools in the `scripts/check.sh` header). The three lines above are written from the `check.sh` header for this README (the explicit `-chdir` form is new text). Replayed in Phase 17 (wave B1-fill, 2026-11-29, Terraform v1.17.1, label: local, no plan, no AWS): `terraform fmt -check -recursive infra/terraform` exit 0 with no output; `init -backend=false` exit 0 and `validate` exit 0 (`Success! The configuration is valid.`) in `envs/course`, `bootstrap` and `envs/emulator` ([L11-terraform.log](docs/agent-runs/phase-17/logs/replay/L11-terraform.log)). Gate 3 of the B2 `check.sh` run passed too, and also ran the offline `terraform test` suites: `modules/emr` 5 passed, 0 failed, and `envs/course` 4 passed, 0 failed ([25-check.log](docs/agent-runs/phase-17/logs/replay/25-check.log)).

Plan, read-only (label: aws, human-run; the plan reads the state bucket and refreshes the live stack, so it needs `scholarchain-ro` and the state bucket):

```bash
export SCHOLARCHAIN_STATE_BUCKET=<output of infra/terraform/bootstrap>
export TF_VAR_budget_email=<the budget alert address; never put it in a file>
(cd infra/terraform/envs/course && terraform init -backend-config="bucket=${SCHOLARCHAIN_STATE_BUCKET}")
AWS_PROFILE=scholarchain-ro bash scripts/plan.sh --require-clean                     # toggles off
AWS_PROFILE=scholarchain-ro bash scripts/plan.sh --analytics on --runtime on --require-clean
```

`plan.sh` writes `NAME.tfplan`, `NAME.txt` and `NAME.record` (commit, tree state, toggles, counts, and the plan file's sha256) to `/tmp/scholarchain-plans` (or `--out-dir`) and prints `PLAN-SUMMARY` and `PLAN-CHECKSUM`. It never applies. The human reads the whole plan and types the sha256 to `deploy.sh` (8.2). Source: `infra/terraform/README.md` "Human steps" 3 and 4, and the `scripts/plan.sh` header. Options added after the Phase 07 text of this README: `--emr-primary-type m5.xlarge` (the default), `--neptune-instance-class db.t4g.medium|db.r6g.large` and `--emr-core-nodes 2|4` (a fixed EMR size for experiment B), and `--name NAME`. The plans actually used are recorded in the "Plans" table of [reports/deployments/2026-11-23-course.md](reports/deployments/2026-11-23-course.md) (Phase 14: 18 rows, one of them never approved or applied, each with sha256, counts and result) and the plan records under `docs/agent-runs/phase-14/evidence/phase-14-close/plans/` and `docs/agent-runs/phase-15/evidence/p15-w1/plans/`, `p15-w2/plans/` (aws). A plan checksum belongs to one plan file: an old checksum in the archive does not approve a new plan. Security scans of the Terraform (Checkov, tflint, tfsec) were **not run** (not installed; `infra/terraform/README.md`, "Security scans (decision T15)").

### 8.2 Who runs what (decision U1, decision F)

| Who | Scripts |
|---|---|
| Agents (and anyone) | `check.sh`, `package.sh` (local build, never pushes), `smoke-test.sh --local`, and `--help` of every script |
| The human, in a plain shell | `plan.sh` (needs `TF_VAR_budget_email`; `scholarchain-ro` is enough, no AWS write), then with the admin profile `scholarchain`: `deploy.sh`, `rollback.sh`, `run-bounded-pipeline.sh`, `run-experiment.sh` for a real run, `cleanup.sh`, and `archive-evidence.sh` (it writes under `docs/agent-runs/`, which agents never write) |

Every script that writes to AWS refuses inside an agent session (`CLAUDECODE` set) and refuses the `scholarchain-ro` profile. `cleanup.sh` does too.

#### The human-approval mechanism (decision U4)

This is the course specification's "documented human-approval mechanism" for deployment:

1. `plan.sh` makes a Terraform plan with the read-only profile. It writes three files to its out-dir (default `/tmp/scholarchain-plans`): `NAME.tfplan` (the plan), `NAME.txt` (the plan text) and `NAME.record` (commit, tree state, toggles, image tag, add, change and destroy counts, and the plan file's sha256). It prints `PLAN-SUMMARY` and `PLAN-CHECKSUM` lines, and never applies.
2. The human reads the whole plan, including IAM changes, replacements and high-cost resources (`infra/terraform/README.md`, "Human steps").
3. The human types the plan's sha256 as `--approved-sha256` to `deploy.sh`, together with `--plan-record NAME.record`. Nothing else authorises an AWS write there.
4. `deploy.sh` refuses (exit 2, nothing changed) when: it runs inside an agent session or with the wrong profile; the tree is dirty; the record's commit is not HEAD; the record says its plan was made on a tree that was not clean (`plan.sh --require-clean`); the image tag differs; the approved sha256 differs from the plan file's actual sha256 (or the record's); the plan file is newer than its record; the record is older than `SCHOLARCHAIN_MAX_PLAN_AGE_HOURS` (default 12); the package record is missing, dirty or for another tag; or the caller's account does not match the bootstrap state bucket. "Plan file newer than its record" is the implemented reading of the work order's "plan file older than the record", which would always refuse, because the record is written after the plan. The human confirms that reading at the gate (`docs/agent-runs/phase-13/orchestrator-notes.md`, "Wave 2 log").
5. Only then, in order: push the image tagged with the first 12 characters of the commit SHA to each ECR repository (an existing tag is not pushed again), `terraform apply` of the saved plan file only (never a fresh apply), wait for the ECS services to be stable within a bound, write `deploy-record.json` (image digests, task-definition revisions before and after), and run `smoke-test.sh --aws`.

**Two-step deploy.** The first apply of a stack creates the ECR repositories, so the images cannot be pushed before it. Step one is a signed runtime-off plan applied with `deploy.sh ... --no-push`. Step two is a second signed runtime-on plan, applied without `--no-push`, which pushes the image first. `--no-push` is refused for a runtime-on plan. `--smoke-health-only` runs only the health, readiness and invalid-JSON checks, for a deploy made before any data is loaded. Both flags are documented in the `deploy.sh` header. `deploy.sh` refuses a plan file newer than its record, and a record older than 12 hours (decision J3). `--no-push` is the two-step deploy. `--smoke-health-only` is used only at AP7 step 6, the runtime-on deploy before any data is loaded. The full `smoke-test.sh --aws` run after the load is the Phase 14 smoke gate (decisions J3 and J8, `docs/agent-runs/phase-13/decisions.md`).

**How a task environment change reaches a running service.** Terraform registers the task-definition revision (deploy path (a)): edit, commit, `plan.sh --runtime on`, then a signed `deploy.sh`. The saved plan file fixes the task environment, and the human approves that file's sha256. The plan text shows the image tag (the `image_tag` output), but not the environment: `container_definitions` appears there as `(known after apply)`. So no AWS write sits outside the approved sha256, although the environment is not readable in the plan text (`infra/terraform/README.md`).

### 8.3 The scripts, in order

Run from the repository root. `<hex>` is the sha256 that `plan.sh` printed. Environment variables are named, never valued. `SCHOLARCHAIN_STATE_BUCKET` is the output of `infra/terraform/bootstrap`. Prerequisite tools: git, terraform, the AWS CLI v2, jq, sha256sum, timeout, curl (7.75 or newer), docker, sbt, shellcheck and Python 3 (each script's header lists its own subset).

| # | Command | Prerequisites | Environment variables (names) | Who and approval point |
|---|---|---|---|---|
| 1 | `bash scripts/check.sh [--out-dir DIR]` | the tools above except AWS CLI; no AWS | `SCHOLARCHAIN_SBT_TIMEOUT_SECONDS`, `XDG_RUNTIME_DIR`, `SCHOLARCHAIN_RECORDS_DIR` | agent or human; no approval. Five gates, stops at the first failure: (1) agent files, JSON validity and the guard's hook tests; (2) `bash -n` and shellcheck on `scripts/`, `.claude/hooks/`, `experiments/` and `load-tests/`, then the offline shell tests; (3) Terraform `fmt -check -recursive`, `init -backend=false` and `validate` in every root, then the offline `terraform test` suites; (4) the dataset manifest and experiment manifest schemas and the EMR stage-argument files; (5) `sbt check`. Writes `check-record.json`. Needs `jq`, `shellcheck`, Terraform 1.11 or newer, Python 3 with PyYAML and `jsonschema`, sbt and a JDK 17 |
| 2 | `bash scripts/package.sh [--allow-dirty] [--out-dir DIR]` | running Docker, sbt | `XDG_RUNTIME_DIR`, `SCHOLARCHAIN_SBT_TIMEOUT_SECONDS`, `SCHOLARCHAIN_RECORDS_DIR` | agent or human; no approval. Builds the Hadoop, entity-resolution and Spark jars and the image, tags it with the first 12 characters of the commit SHA, never pushes. Refuses a dirty tree unless `--allow-dirty`, and `deploy.sh` refuses a dirty record. Writes `package-record.json` (jar sha256, image tag, local image ID) |
| 3 | `AWS_PROFILE=scholarchain-ro bash scripts/plan.sh [--analytics on\|off] [--runtime on\|off] [--name NAME] [--out-dir DIR] [--require-clean] [--emr-primary-type m5.xlarge] [--neptune-instance-class db.t4g.medium\|db.r6g.large] [--emr-core-nodes 2\|4]` | `terraform init` done in `infra/terraform/envs/course` (8.1). **A plan meant to be deployed needs `--require-clean`**: `deploy.sh` refuses any plan record made on a dirty tree | `AWS_PROFILE`, `SCHOLARCHAIN_STATE_BUCKET`, `TF_VAR_budget_email` | the human. Read-only. **Approval point 1:** the human reads the plan and the checksum. The security-relevant changes (IAM, API Gateway mapping) also need code-reviewer review before any apply. Without `--require-clean` the plan is for review only |
| 4 | `AWS_PROFILE=scholarchain bash scripts/deploy.sh --plan-record NAME.record --approved-sha256 <hex> [--package-record FILE] [--out-dir DIR] [--smoke-health-only]`, or with `--no-push` for step one of the two-step deploy | a clean committed tree, a clean package record for HEAD, a signed plan | `AWS_PROFILE`, `SCHOLARCHAIN_STATE_BUCKET`, `SCHOLARCHAIN_RECORDS_DIR`, `SCHOLARCHAIN_MAX_PLAN_AGE_HOURS`, `SCHOLARCHAIN_STABLE_TIMEOUT_SECONDS` | the human only. **Approval point 2:** typing `--approved-sha256`. Writes `deploy-record.json` |
| 5 | `bash scripts/smoke-test.sh --local http://127.0.0.1:PORT [--health-only] [--question TEXT]`, and `AWS_PROFILE=scholarchain bash scripts/smoke-test.sh --aws URL [--health-only] [--question TEXT]`, and `bash scripts/smoke-test.sh --self-test` (offline SigV4 signer check) | `--local`: `ServiceMain --store fixture` running on `127.0.0.1` with `SCHOLARCHAIN_SERVICES_AUTH_MODE=local`. `--aws`: the deployed API URL, the script's own SigV4 signer (bash and openssl; decision K34, because curl 7.81 `--aws-sigv4` mis-canonicalises `%3A` in paths), a signing identity with `execute-api:Invoke` | `AWS_PROFILE` (`--aws` only), `SCHOLARCHAIN_SMOKE_QUESTION`, `SCHOLARCHAIN_SMOKE_QUERY_WAIT_SECONDS`, `SCHOLARCHAIN_RECORDS_DIR` | `--local`: agent or human. `--aws`: the human (it makes one model call and spends credits). Six checks: `/healthz`, `/readyz`, a sync query with a verified, evidence-citing claim, `GET /v1/evidence/{id}`, an idempotent replay (`Idempotent-Replayed: true`), and invalid JSON (`400 INVALID_JSON` with a trace ID). Credentials reach curl only through `-K -` on standard input |
| 6 | `AWS_PROFILE=scholarchain bash scripts/run-bounded-pipeline.sh --upload-only`, then `AWS_PROFILE=scholarchain bash scripts/run-bounded-pipeline.sh --profile NAME --slice SLICE [--run-label LABEL] [--package-record FILE] [--timeout-seconds N] [--poll-seconds N] [--stop-on-timeout] [--out-dir DIR]` | the EMR cluster up and WAITING or RUNNING (analytics toggle on, applied with a signed plan), the slice's DBLP file in the raw bucket, a clean package record | `AWS_PROFILE`, `SCHOLARCHAIN_STATE_BUCKET`, `SCHOLARCHAIN_RECORDS_DIR` | the human only. Profiles are `dblp-only` and `enriched` (`enriched` only on slice `tier-main`). Twelve EMR steps in the state machine's order (j01 to j09, entity-resolution, spark, exports; the recorded runs show 12/12 steps, `experiments/results/phase-15/derived/tables.md`). Writes `pipeline-record.json` (commit, snapshot labels, run IDs, configuration hash, output prefixes, final state). A failed execution is recorded and never retried; a rerun needs a new `--run-label`. It does not start the loader, which is a printed next human step |
| 7 | `AWS_PROFILE=scholarchain bash scripts/run-experiment.sh --manifest experiments/manifests/NAME.json --approved-ceiling-usd N [--results-dir D] [--upload-s3]`, and `bash scripts/run-experiment.sh --manifest experiments/manifests/NAME.json --check-only` | a committed, unchanged manifest and runner, a clean tree | `AWS_PROFILE`, `SCHOLARCHAIN_STATE_BUCKET`, `SCHOLARCHAIN_BUCKET_REPORTS` (`--upload-s3`), `SCHOLARCHAIN_EXPERIMENT_RESULTS_DIR`; experiment C also reads `SCHOLARCHAIN_ECS_CLUSTER`, `SCHOLARCHAIN_WORKER_SERVICE`, `SCHOLARCHAIN_EMBED_QUEUE_URL` | the human only for a real run; `--check-only` calls no AWS. **Approval point 3:** `--approved-ceiling-usd`, which must be at least the manifest's hard ceiling. Writes a new run folder (never overwritten) with `run-record.json` |
| 8 | `AWS_PROFILE=scholarchain-ro bash scripts/archive-evidence.sh --phase NN [--label L] [--records-dir D] [--plans-dir D] [--experiments-dir D] [--include F]... [--cloudwatch --start ISO --end ISO] [--export-dynamodb] [--s3-copy]` | the records and run folders to copy; `--s3-copy` needs the admin profile | `AWS_PROFILE`, `SCHOLARCHAIN_STATE_BUCKET`, `SCHOLARCHAIN_BUCKET_REPORTS` (`--s3-copy`), `SCHOLARCHAIN_RECORDS_DIR`, `SCHOLARCHAIN_EXPORT_MAX_ITEMS`, `SCHOLARCHAIN_ARCHIVE_MAX_FILE_BYTES` | the human only. Copies plain-text records into `docs/agent-runs/phase-NN/evidence/<label>/`, redacts the account number to `<account-id>`, and fails with nothing copied if a 12-digit number remains. Run it before `cleanup.sh` |
| 9 | `bash scripts/cleanup.sh --list-only` (with `AWS_PROFILE=scholarchain-ro`), then `AWS_PROFILE=scholarchain bash scripts/cleanup.sh --yes-destroy-course` | the evidence archived (row 8) | `SCHOLARCHAIN_STATE_BUCKET`, `TF_VAR_budget_email`, `AWS_PROFILE` | the human only. **Approval point 4:** the explicit `--yes-destroy-course` flag after reading the listing. It keeps the reports, logs and state buckets. Deleting the evidence buckets is separate: `--yes-destroy-course --delete-evidence-buckets --archive-location TEXT --archive-manifest FILE` |
| 10 | `AWS_PROFILE=scholarchain bash scripts/rollback.sh --deploy-record FILE [--to before\|after] [--out-dir D] [--list]` | a `deploy-record.json` from an earlier deploy | `AWS_PROFILE`, `SCHOLARCHAIN_STATE_BUCKET`, `SCHOLARCHAIN_RECORDS_DIR`, `SCHOLARCHAIN_STABLE_TIMEOUT_SECONDS` | the human only (`--list` is read-only). Points each ECS service back at a recorded task-definition revision and waits for stability. It never runs Terraform and deletes nothing. Afterwards, plan again at the earlier commit so Terraform matches |

`rollback.sh` is row 10 because it belongs with `deploy.sh` (it is named by `/rollback`), not because it runs last.

### 8.4 The bounded cloud sample, and deploy and smoke test

Label: aws, human-run. The exact, ordered sequence for the first real run (Phase 14 AP7: package, the signed analytics-on plan and `--no-push` deploy, the DBLP slice upload, `run-bounded-pipeline.sh --upload-only`, the pipeline on a slice, the signed runtime-on plan and deploy, the loader step, the smoke test, then the toggles-off plan) is in `infra/terraform/README.md`, section "Phase 14 AP7 command sequence". It is not copied here, so there is one copy to keep correct. The core commands are rows 2 to 6 of 8.3:

```bash
bash scripts/package.sh
AWS_PROFILE=scholarchain-ro bash scripts/plan.sh --analytics on --runtime off --require-clean --name NAME
AWS_PROFILE=scholarchain bash scripts/deploy.sh --plan-record /tmp/scholarchain-plans/NAME.record --approved-sha256 <hex> --no-push
AWS_PROFILE=scholarchain bash scripts/run-bounded-pipeline.sh --upload-only
AWS_PROFILE=scholarchain bash scripts/run-bounded-pipeline.sh --profile dblp-only --slice tier-small --run-label LABEL
AWS_PROFILE=scholarchain-ro bash scripts/plan.sh --analytics off --runtime on --require-clean --name NAME2    # then deploy.sh without --no-push
AWS_PROFILE=scholarchain bash scripts/smoke-test.sh --aws <api-endpoint>
```

Slices that were run, with their record (label: aws): `ap7-tier-small-8` (Phase 14, run 8 after seven failed or cancelled attempts, each cause and fix in `docs/agent-runs/phase-14/decisions.md`, K12 to K27; pipeline 39 min 21 s, Neptune 8,306,611 vertices and 19,796,466 edges, verification 12/12; `docs/agent-runs/phase-14/final-report.md` section 2; `docs/agent-runs/phase-14/evidence/phase-14-close/records/pipeline-record.json`); `tier-tiny` (experiment A) and `tier-small` on 2 and 4 core nodes (experiment B) in Phase 15 (`experiments/results/phase-15/derived/tables.md`). The first smoke run that passed 6 of 6 is `docs/agent-runs/phase-14/evidence/phase-14-close/records/smoke-record.json` (commit `066ef74`, 2026-11-25T22:51:39Z, result PASS; the record holds the API invoke URL of the stack that was destroyed on 2026-11-28, so it can no longer be called). A smoke run is the human's, because it makes a model call and spends credits. The profile and slice names (`dblp-only`, `tier-small`) are the ones the Phase 14 records used. This is the only bounded cloud sample of this README. The 10k and 50k comparison is experiment B (8.6).

### 8.5 API query examples

The route reference, with request and response fields, error codes, idempotency and authentication modes, is [docs/api.md](docs/api.md). Recorded request and response shapes, run against the code by the contract tests, are in [modules/services/src/test/resources/contracts/](modules/services/src/test/resources/contracts/) (for example `query-sync.request.json`, `query-sync.response.json`, `query-async.response.json`, `evidence.response.json`, `explain.response.json`, `graph-neighbors.response.json`, and the `error-*.response.json` files). Label: fixture.

Calling the service:

- **Local (fixture):** with `ServiceMain --store fixture` running (section 2), `curl -s -X POST http://127.0.0.1:18080/v1/query -H 'Content-Type: application/json' -d @modules/services/src/test/resources/contracts/query-sync.request.json`. The fixture mode answers only the recorded questions. Replayed in Phase 17 (wave B1-fill, 2026-11-29, label: fixture) against the service started as in section 2 (host process from the packaged jar, port 18080, the same port as the line): the line exactly as written returned HTTP 200, body `state` `SUCCEEDED` and `answerStatus` `VERIFIED` (the body's top-level keys are `answer`, `jobId`, `queryId` and `state`, so `answerStatus` is a nested field). The replay added `-o` and `-w` only, to keep the body out of the log ([L13-curl.log](docs/agent-runs/phase-17/logs/replay/L13-curl.log), service log [L13-service-run.log](docs/agent-runs/phase-17/logs/replay/L13-service-run.log)). The service was stopped afterwards and `/healthz` no longer answered (connection refused). The request file and the route are from `docs/api.md` section 4 and the contract directory.
- **AWS (the stack no longer exists):** every call is SigV4-signed (`execute-api`, the human's profile); `scripts/smoke-test.sh --aws` does the signing. The shapes of the calls are in `docs/api.md` section 11 ("not replayed"). Known gateway limit for long synchronous queries: section 9.

Recorded answers from the live stack (label: aws, not re-runnable now; the human ran them):

| Record | What it shows |
|---|---|
| `docs/agent-runs/phase-14/evidence/phase-14-close/records/smoke-record.json` | Phase 14 full smoke, 6 of 6 checks PASS: sync query 200 with `answerStatus=VERIFIED`, evidence lookup 200, idempotent replay (`Idempotent-Replayed=true`), invalid JSON 400 `INVALID_JSON`. The answer body is not stored in the record (the script never prints response bodies) |
| `docs/agent-runs/phase-15/evidence/p15-w2-records/experiments/demo-p15-w2-1/smoke-record.json`, `demo-p15-w2-2/` and `demo-p15-w2-3/` (mode `aws`) | Phase 15 demonstration queries: `answerStatus` VERIFIED, VERIFIED and PARTIALLY_SUPPORTED. The first live Neptune graph read through `/v1/graph` is in `docs/agent-runs/phase-15/final-report.md` section 1. (The `smoke-record.json` under `p15-demo/records/` and `p15-w2-records/records/` is a local-mode record of 2026-11-23, not an AWS record) |
| `experiments/results/phase-15/derived/tables.md` and `e-per-mode-group.csv` | Experiment E (retrieval modes, 2 repeats): graph 32/32 VERIFIED; fused 17 VERIFIED, 14 PARTIALLY_SUPPORTED and one 202; vector 19 PARTIALLY_SUPPORTED and 13 INSUFFICIENT_EVIDENCE. Evaluation and caveats: [docs/evaluation.md](docs/evaluation.md) group 4 |

The answer text itself is shown in the demonstration recording (https://youtu.be/WXBWYnAM2uk) and in the Phase 16 answer-quality evaluation ([docs/evaluation.md](docs/evaluation.md) group 4; raw outputs `experiments/results/phase-16/4-answers/`).

### 8.6 The experiments

Ten manifests are in `experiments/manifests/`: `exp-a-baseline`, `exp-b-scale-2core`, `exp-b-scale-4core`, `exp-c-embedding-backlog`, `exp-d-query-load`, `exp-d-query-load-c100`, `exp-e-retrieval-modes`, `exp-e-retrieval-modes-2rep`, `exp-f-api-task-stop` and `exp-f-failure-recovery`. They are committed and approved (Phase 13 gate, then Phase 15 changes recorded in `docs/agent-runs/phase-15/decisions.md`), and their committed versions are the ones Phase 15 ran. Experiments run in Phase 15 (aws): A, B (2 core and 4 core), C, D (concurrency 1, 10 and 50), E (2 repeats) and F-api (attempt 2). Not run: `exp-d-query-load-c100`, `exp-e-retrieval-modes` (the 4-repeat form; the 2-repeat form ran) and `exp-f-failure-recovery` (`docs/agent-runs/phase-15/final-report.md` section 1). The B comparison is resource scaling (2 versus 4 core nodes, each fixed for its run), not automatic elasticity (instructor condition A6). Results: [experiments/results/phase-15/summary.md](experiments/results/phase-15/summary.md) (frozen; its errata are in [reports/final-report.md](reports/final-report.md)), [derived tables and plots](experiments/results/phase-15/derived/tables.md), [docs/evaluation.md](docs/evaluation.md) group 5. Each manifest carries its resource limits, a cost estimate, a hard cost ceiling, a duration cap and an output prefix, validated by `experiments/manifest.schema.json` (`python3 -B -I experiments/scripts/validate_manifests.py`, which `check.sh` runs). The hard ceilings sum to 20.50 USD against the 25 USD course ceiling, as the validator printed in the Phase 17 replay ([L15b-validate-manifests.log](docs/agent-runs/phase-17/logs/replay/L15b-validate-manifests.log) line 13; the Phase 13 figure of 14.25 USD, `docs/agent-runs/phase-13/agent-report-experiment-engineer-r1.md`, is stale).

A manifest cannot name the commit that contains it, so each was committed with a placeholder `approvedCommit` of 40 zeros, and the human then ran `experiments/scripts/set-approved-commit.sh COMMIT_SHA` and committed the result (it refuses a SHA that is not HEAD or an ancestor, and an already approved manifest). `run-experiment.sh` accepts only a manifest that is committed and unchanged, and refuses an untracked or modified manifest or runner, a dirty tree, an `approvedCommit` that is not HEAD or an ancestor, and a missing or too small `--approved-ceiling-usd`.

Reproduction commands (the real runs are aws and human-run; the `--check-only` form is local and calls no AWS). The sequence is the one the human used in Phase 15 window 2 ([docs/agent-runs/phase-15/runbook-window2.md](docs/agent-runs/phase-15/runbook-window2.md), steps 2, 3 and 7). `P`, `R` and `X` are the human's plans, records and results directories. `N` is at least the manifest's `cost.hardCeilingUsd`:

```bash
AWS_PROFILE=scholarchain-ro bash scripts/plan.sh --analytics on --runtime off --emr-core-nodes 2 \
  --emr-primary-type m5.xlarge --name p15-w2-b2-on --out-dir "$P" --require-clean
# deploy with --no-push, then:
export AWS_PROFILE=scholarchain SCHOLARCHAIN_PACKAGE_RECORD="$R/package-record.json" \
  SCHOLARCHAIN_EXP_EMR_NODE_HOURLY=0.24 SCHOLARCHAIN_EXPERIMENT_RESULTS_DIR="$X"
bash scripts/run-experiment.sh --manifest experiments/manifests/exp-b-scale-2core.json --check-only
bash scripts/run-experiment.sh --manifest experiments/manifests/exp-b-scale-2core.json --approved-ceiling-usd 2
bash scripts/run-experiment.sh --manifest experiments/manifests/exp-c-embedding-backlog.json --approved-ceiling-usd 1
bash scripts/run-experiment.sh --manifest experiments/manifests/exp-d-query-load.json --approved-ceiling-usd 3
bash scripts/run-experiment.sh --manifest experiments/manifests/exp-e-retrieval-modes-2rep.json --approved-ceiling-usd N
bash scripts/run-experiment.sh --manifest experiments/manifests/exp-f-api-task-stop.json --approved-ceiling-usd 1.5
```

The ceilings are those of the runbook (B 2-core 2, C 1, D 3, F-api 1.5 USD; B 4-core 3 in step 3). The E line uses the 2-repeat manifest that ran (decision of 2026-11-27 in `docs/agent-runs/phase-15/decisions.md`; the runbook text names the 4-repeat manifest from before that decision), with `N` of at least its hard ceiling, 2.0. Experiment A and the window-1 steps are in [docs/agent-runs/phase-15/runbook-window1.md](docs/agent-runs/phase-15/runbook-window1.md). The B runs fix the cluster size with `--emr-core-nodes` (resource scaling, instructor condition A6).

Evaluation reproduction (Phase 16, label: local, no AWS): `python3 -B experiments/evaluation/regenerate.py <label> --against sha256sums` regenerates every table and plot of `docs/evaluation.md` into a scratch folder and compares each file's sha256 with the freeze (`experiments/results/phase-16/SHA256SUMS`, 88 files). The script's default scratch root is a fixed path under `/tmp` (`SCRATCH` in the script), so a grader may need to create it. The orchestrator's observed result is in `docs/evaluation.md` section 8.2; documentation-engineer did not replay it (section 11).

Experiment C is a scaling-policy test, not a drain-time measurement (section 9). The entity-resolution gold-set evaluation has its own commands in `modules/entity-resolution/README.md` (`resolve`, then `evaluate`; label: local).

### 8.7 Cleanup

Cleanup is the human's. It was planned for Monday 2026-11-30 and the human ran it on **2026-11-29** (list-mode rehearsal, evidence archive, the final cleanup, then the second inventory and a read-only check; results below). The runtime stack is already gone (toggles-off deploy, 2026-11-28). The sources are the `scripts/cleanup.sh` header and `infra/terraform/README.md` ("Cleanup"). The commands, in order:

```bash
AWS_PROFILE=scholarchain-ro bash scripts/archive-evidence.sh --phase NN --label LABEL   # copy the records first (8.3 row 8)
AWS_PROFILE=scholarchain-ro bash scripts/cleanup.sh --list-only                         # inventory, DELETE and KEEP listing, the plans; changes nothing
AWS_PROFILE=scholarchain bash scripts/cleanup.sh --yes-destroy-course                   # the final cleanup (admin profile; refuses inside an agent session)
AWS_PROFILE=scholarchain-ro bash scripts/cleanup.sh --list-only                         # the second inventory
```

Deleting the evidence buckets too is separate and archive-gated: `AWS_PROFILE=scholarchain bash scripts/cleanup.sh --yes-destroy-course --delete-evidence-buckets --archive-location TEXT --archive-manifest FILE` (it refuses unless the checksum manifest of the archive verifies). It is not planned for this submission.

What cleanup distinguishes (`scripts/cleanup.sh` header; spec "Cleanup requirements"): the default `--yes-destroy-course` deletes every hourly and costly resource (ephemeral EMR resources, ECS services and tasks, load balancers and networking, Neptune, the S3 Vectors indexes and bucket, and the other Terraform-managed stores) and the regenerable buckets (raw, curated, graph, rag, artifacts), and it **keeps** the reports and logs (evidence) buckets and the Terraform state bucket. The kept buckets still expire objects by lifecycle rule (logs after 30 days, noncurrent reports versions after 30 days), so the evidence is copied into this repository first with `scripts/archive-evidence.sh`. The deliverable entry is D20 in [docs/deliverables.md](docs/deliverables.md). `--list-only` was to be exercised in Phase 15 (`docs/agent-runs/phase-14/final-report.md` section 5, "Verification the human runs before Phase 15"); the destroy mode had not been run on this stack before 2026-11-29.

**What was observed on 2026-11-29** (the human's runs; documentation-engineer did not replay them; detail in [docs/runbook.md](docs/runbook.md) section 9):

- **Evidence archive before the cleanup:** `archive-evidence.sh --phase 17 --label p17-final --export-dynamodb`, RESULT: PASS ([archive-record.json](docs/agent-runs/phase-17/evidence/p17-final/archive-record.json)): `RunLedger` 113 items ([RunLedger.json](docs/agent-runs/phase-17/evidence/p17-final/dynamodb/RunLedger.json), `Count` line 7583) and `EvidenceBundle` 787 items ([EvidenceBundle.json](docs/agent-runs/phase-17/evidence/p17-final/dynamodb/EvidenceBundle.json), `Count` line 16467), both `truncated=false` (the human's account; neither export has a `NextToken`); checksums in [evidence-manifest.sha256](docs/agent-runs/phase-17/evidence/p17-final/evidence-manifest.sha256). The three files under `evidence/p17-final/records/` are leftovers from 2026-11-23 at commit `e7930203`, not Phase 17 runs.
- **Rehearsal** ([cleanup-rehearsal.log](docs/agent-runs/phase-17/logs/cleanup-rehearsal.log); `--list-only`, `scholarchain-ro`): PRECHECK 0 to add, 16 to change, 0 to destroy; 150 DELETE and 13 KEEP ([will-delete.txt](docs/agent-runs/phase-17/logs/cleanup/will-delete.txt), [will-keep.txt](docs/agent-runs/phase-17/logs/cleanup/will-keep.txt)); destroy plan 0 to add, 0 to change, 150 to destroy, nothing from the evidence module; RESULT: PASS list only.
- **Final cleanup** ([cleanup-final.log](docs/agent-runs/phase-17/logs/cleanup-final.log); `--yes-destroy-course`, admin profile, plain shell, without `--delete-evidence-buckets`): RESULT: PASS. Inventory 189 entries before ([inventory-before.txt](docs/agent-runs/phase-17/logs/cleanup/inventory-before.txt)) and 39 after ([inventory-after.txt](docs/agent-runs/phase-17/logs/cleanup/inventory-after.txt)): the 13 evidence-module resources plus 26 data sources. The change apply reported "11 changed" against 16 planned; the human assumes the other 5 bucket policies, shown as "known after apply", came out identical, which is **not confirmed**. The destroy reported "150 destroyed".
- **Retained, and why:** the 13 resources of `module.data_lake_evidence`: for each of the reports and logs buckets, the bucket, lifecycle configuration, ownership controls, bucket policy, public access block and encryption configuration (12), plus the versioning of the reports bucket (1). They keep the evidence; the lifecycle rules still expire logs after 30 days and noncurrent report versions after 30 days. The 26 data sources are not resources. The state bucket (`infra/terraform/bootstrap`) is outside the course state and holds the Terraform state. The project creates no KMS key, and no ScholarChain secret remains.
- **Post-cleanup check** ([post-cleanup-check.log](docs/agent-runs/phase-17/logs/cleanup/post-cleanup-check.log); read-only, us-east-1, 2026-11-29 19:40 UTC): zero EMR clusters, Neptune clusters, ECS clusters, running EC2 instances, NAT gateways, Elastic IPs, load balancers, VPC endpoints, ScholarChain DynamoDB tables, ECR repositories, secrets, S3 vector buckets and Step Functions state machines; three ScholarChain buckets remain (state, reports, logs). The account also holds resources of an unrelated project, outside this state and untouched.

### 8.8 Command lines checked against the script headers

On 2026-11-29 documentation-engineer read the `Usage:` block in the header of each script and compared it with the command lines of 8.3 and 8.4. It did not run the scripts then. Wave B2 later ran `--help` of every script and wave B1-fill ran `run-experiment.sh --check-only` once (section 11). Result: eight rows matched as written; `plan.sh` and `smoke-test.sh` had gained options since the Phase 07 text and their rows were updated (the "Match" column says which).

| Script | Usage line checked | Match |
|---|---|---|
| `check.sh` | `scripts/check.sh [--out-dir DIR]` | yes |
| `package.sh` | `scripts/package.sh [--allow-dirty] [--out-dir DIR]` | yes |
| `plan.sh` | `scripts/plan.sh [--analytics on\|off] [--runtime on\|off] [--name NAME] [--out-dir DIR] [--require-clean] [--emr-primary-type m5.xlarge] [--neptune-instance-class db.t4g.medium\|db.r6g.large] [--emr-core-nodes 2\|4]` | updated (the Phase 07 text lacked the last three options) |
| `deploy.sh` | the two `Usage:` lines (`--plan-record`, `--approved-sha256`, `--package-record`, `--out-dir`, `--smoke-health-only`; and `--no-push`) | yes |
| `smoke-test.sh` | `--local URL` and `--aws URL`, each with `[--health-only] [--question TEXT] [--out-dir DIR]`, and `--self-test` | updated (`--self-test` and the in-script signer) |
| `run-bounded-pipeline.sh` | the three `Usage:` lines (`--profile NAME --slice SLICE`, `--stage-args-dir DIR`, `--upload-only`) | yes |
| `run-experiment.sh` | the two `Usage:` lines (`--approved-ceiling-usd N`, `--results-dir`, `--upload-s3`; and `--check-only`) | yes |
| `archive-evidence.sh` | `--phase NN [--label LABEL] [--records-dir DIR] [--plans-dir DIR] [--experiments-dir DIR] [--include FILE]... [--cloudwatch --start ISO --end ISO] [--export-dynamodb] [--s3-copy]` | yes |
| `cleanup.sh` | the three `Usage:` lines (`--list-only`, `--yes-destroy-course`, `--delete-evidence-buckets --archive-location --archive-manifest`) | yes |
| `rollback.sh` | `--deploy-record FILE [--to before\|after] [--out-dir DIR] [--list]` | yes |

Agents run only `check.sh`, `package.sh`, `smoke-test.sh --local`, `--help`, `bash -n` and shellcheck (decision U1). Every other script run is the human's and is documented from the records of Phases 14 and 15 (section 11).

## 9. Known limits

Listed so a reader does not take a recorded design for a verified one. Each names its source. None is hidden, and none was measured by this README.

### Phase 9 (runtime agents), from `docs/agent-runs/phase-09/human-gate.md` "Dispositions"

- **Affiliation claims check only the researcher** (review finding 6). Fixing it needs a prompt or schema change and a new recording.
- **Three planner misses**, questions b37, b38 and b44, need a prompt or schema change and a new recording. They are not fixed.
- **The budget check does not reserve the output cap.** With the 50,000-token budget, the worst recorded question used about 43k tokens.
- **A path through an unresolved author is removed rather than shown.** `sc-mention` IDs cannot be hop endpoints, because core rejects them. A true path through an unresolved author therefore does not appear.
- **One DBLP person can appear under two IDs** ("Dacheng Tao"). The split is upstream. Entity resolution is out of scope for this fix, and the runtime abstains correctly.
- **The Neptune query templates were untested on live Neptune until Phase 14 (superseded).** The loaded Neptune answered the Phase 14 smoke query and the Phase 15 demonstration queries (records in section 8.5, label aws). Still open from the live runs: a cold Neptune can exceed the 10 s graph read timeout, and the first warm-up smoke after the Neptune start abstained on it (`docs/agent-runs/phase-15/final-report.md` section 1, last row; "probable", not confirmed).

### Phase 17 (documentation replay)

- **`modules/services/README.md` "Local smoke run, fixture mode" omits settings the service needs.** Its `sbt ... ServiceMain --store fixture` command ends the variable list with `...` and shows only three `SCHOLARCHAIN_SERVICES_*` variables. Wave B2 found that about 15 more settings are required even in fixture mode (the `SCHOLARCHAIN_AWS_REGION`, seven `SCHOLARCHAIN_BUCKET_*`, `SCHOLARCHAIN_VECTOR_BUCKET`, `SCHOLARCHAIN_TABLE_PREFIX`, `SCHOLARCHAIN_NEPTUNE_ENDPOINT`, `SCHOLARCHAIN_NEPTUNE_LOAD_ROLE_ARN`, `SCHOLARCHAIN_ANTHROPIC_SECRET_ID` and `SCHOLARCHAIN_VOYAGE_SECRET_ID` settings), and it needs `--root` when it runs from the packaged jar. Without them it stops at start (`No configuration setting found for key 'storage.region'`). That file is service-engineer's and is not changed in Phase 17. Section 2 has the replayed form and the setting names. Evidence: [docs/agent-runs/phase-17/agent-report-documentation-engineer-b2.md](docs/agent-runs/phase-17/agent-report-documentation-engineer-b2.md), findings 1 to 3.
- **The service image cannot be exercised on Docker Desktop for WSL through the host's loopback.** The container attempt failed (smoke test exit 1, section 11 row L12) and is kept as a negative result.
- **The log masking of `scripts/lib/common.sh` (`sc_mask_registry`) replaces only whole 12-digit runs, so Terraform's shortened IDs keep a partial account number** (owner infra-engineer; no script change in Phase 17). Terraform's "Still destroying" lines shorten IDs longer than 80 characters in the middle, and the first and last three digits of the account number survived on 22 lines of `docs/agent-runs/phase-17/logs/cleanup-final.log` (found by `docs/agent-runs/phase-17/review-report-2.md`, Part B finding 1). The human masked those 22 lines in place with `<account-id>` before the commit (decision P17-H9, a disclosed manual redaction of evidence; the original stays outside the repository). The file's sha256 in the release manifest is the value after that redaction. Any later cleanup log needs the same check, or a masking fix by infra-engineer.

### Phase 10 (services), `docs/agent-runs/phase-10/human-gate.md` (HD-m3)

- **An evidence lookup can report the provenance of an earlier graph run than the answer that cites it, when more than one run is loaded.** The course deployment serves one run.

### Phase 11 (coverage), `docs/agent-runs/phase-11/human-gate.md`

- **Entity resolution merges two works with the same title and year whose author lists are in reverse order** (score 0.9866). Usually they are the same paper. Two distinct works with the same title, year and authors would be merged (G2, with the entity-resolution freeze A8 keeping the module unchanged).
- **More concurrent stalled connections than the service's front pool (106 threads with defaults) can delay other callers** until their read deadlines pass. API Gateway stage throttling is the limit in front of it (G4).

### Phase 13 (automation)

- **No module consumes the embedding queue.** The queue-scaled `worker-service` is a scaling-policy demonstration: its tasks hold for 30 minutes and never call Voyage. Phase 15 experiment C measures queue depth and task counts, and drain time is not measured (decision H1). Real embedding runs as a one-off task of the `worker` task definition (`infra/terraform/README.md`, "Embedding workers").
- **The entity-resolution EMR step may run out of memory** on the 8 GiB primary node. `resolve` needs about 7 to 8 GB of heap, and the wrapper uses 70 percent of the node. The human decided (J1, `docs/agent-runs/phase-13/decisions.md`): an m5.xlarge primary node for the AP7 run, keeping the slice size, through a recorded `plan.sh` option for the EMR primary instance type (see `infra/terraform/README.md`). Superseded by the runs: the Phase 14 AP7 run 8 and the Phase 15 runs used the m5.xlarge primary node and their entity-resolution steps ended successfully (12/12 steps, `experiments/results/phase-15/derived/tables.md`). The first Phase 14 attempts failed for other causes, recorded in `docs/agent-runs/phase-14/decisions.md` (K12 to K27); EMR rejected `m5.large` (`infra/terraform/README.md`, "Known limits and accepted gaps").
- **Past 10,000 name matches, a researcher-name lookup abstains as `RESEARCHER_NOT_FOUND`**, not `AMBIGUOUS_RESEARCHER`, because core forbids that code with fewer than 2 candidates. This is limit R4 of Phase 9 H16, accepted as a known limit by decision J6 (`docs/agent-runs/phase-13/agent-report-rag-engineer-t2.md`, ASSUMPTIONS and RISKS).
- **A session in auto mode may approve commands without a permission prompt**, so the prompt backstop for the documented guard gaps is weaker. No settings change was made this phase (decision J4). See the known limits in `docs/agents.md`.
- **The EMR pipeline, the API Gateway caller-header mapping, the container health check and the `run-task` entry-point overrides were statically checked only in Phase 13 (superseded).** They ran in Phases 14 and 15 (`reports/deployments/2026-11-23-course.md`; the smoke checks passed 6 of 6 in Phase 14).
- **`retrievalMode` exists for experiment E.** `POST /v1/query` accepts the optional `retrievalMode` (`fused`, the default, `graph` or `vector`). Experiment E compared the three modes on the deployed API in Phase 15 (2 repeats; results in section 8.5 and [docs/evaluation.md](docs/evaluation.md) group 3). It is a measurement option, not a quality claim; the evaluation lists the caveats (for example retrieval at ceiling, section 10.5 there).
- **The route groups stay in the one `api` service, and there is no SQS query queue.** Both are options, not changes (Phase 10 S2 and S3).
- **J10 deferrals of Phase 13 (README text).** The README section 8 drift (review-2 N3 and finding 16, `docs/agent-runs/phase-13/review-report-2.md`) is fixed by the Phase 17 rewrite of sections 8.1 to 8.8 (owner: documentation-engineer; B3 re-checks it). The cost-text difference (N6: the Terraform variable description for the m5.xlarge primary node said "about 0.096 USD per hour more", the README said +0.12 with the EMR fee; owner infra-engineer) was not re-checked: a search of `infra/terraform/envs/course/variables.tf` on 2026-11-29 did not find the phrase, so the text may have changed, and that is unverified. The `scripts/check.sh` header now lists `experiments/` and `load-tests/` in gate 2 (observed in the header).

### Nothing was implemented, or not run (stated plainly)

- **OpenSearch:** not implemented. There is no OpenSearch module and no hot or hybrid tier (`infra/terraform/README.md`, "Optional OpenSearch: not deployed").
- **GitHub Actions:** not implemented. There is no `.github/workflows/` (optional in the spec; decision U11, `docs/agent-runs/phase-13/prompt.md`).
- **Security scans of the Terraform:** Checkov, tflint and tfsec were not installed and not run (`infra/terraform/README.md`, "Security scans (decision T15)"; `docs/agent-runs/phase-12/logs/phase-12-validation.log`). code-reviewer read the IAM scope (`docs/agent-runs/phase-12/review-report.md`).
- **Experiments not run:** `exp-d-query-load-c100`, the 4-repeat `exp-e-retrieval-modes`, and `exp-f-failure-recovery` (8.6). The embedding queue has no consumer, so the dead-letter behaviour was not shown (Phase 15 list below).
- **Instructor condition A10 (the 25 USD ceiling, AWS before credits plus all API costs) is recorded as NOT MET on the strict basis** (`docs/agent-runs/phase-15/human-gate.md`, "A10"): the November AWS bill was about 50.80 USD with tax, including an accidental Neptune deployment outside the project on 2026-11-21 to 22 of 27.86 USD pre-tax; project-only about 18.8 USD with tax, with model and Voyage spend on top. The instructor has not agreed to the exclusion. **Billed totals read on 2026-11-29 after 13:38 CST** (label `aws`, billed, as posted; November month to date; the figures lag about a day, may miss the hours of the cleanup, and the November invoice is final only in December; [billed-totals.md](docs/agent-runs/phase-17/billed-totals.md); also `docs/evaluation.md` sections 6.2, 9.1 and 9.3): AWS $50.87 before credits (Neptune $31.05, EC2 compute $6.90, EC2 other $2.92, EMR $1.55, others $1.88, which is $44.30 before tax, plus tax $6.57), Anthropic $0.95 (console "data as of Nov 29, 6:33 PM UTC"), Voyage $0.00. **Strict basis** (AWS before credits plus all API costs): $50.87 + $0.95 + $0.00 = $51.82, above the $25 ceiling: **A10 NOT MET**. **Project-only basis** (without the 2026-11-21 to 22 accidental Neptune deploy, $27.86 before tax): AWS about $18.9 with tax, about $19.85 with the API costs; the instructor has not agreed to that exclusion, and this README does not claim it. **Credits (A11):** $50.87 before credits; $49.43 of a $50.00 AWS Student Builder promotional credit applied; about $1.44 out of pocket. The earlier figure of about 50.80 USD above was the Phase 15 reading.

### Carried items by phase (each with owner and record)

Not fixed in Phase 17, which allows no change to code, tests, prompts, scripts or Terraform. Line numbers are as cited in the named record and may have drifted.

**Phase 14** (`docs/agent-runs/phase-14/final-report.md` section 5, open code findings, all MINOR):

| Owner | Item | Record |
|---|---|---|
| spark-engineer | K18 findings 1 to 4 (vacuous "distinct run ID" assertion; bare `NoSuchElementException` paths in `Inputs.identity`; untested cache input forms; README `""` no-cache encoding). The human planned fixes 1 and 4 at the gate; not verified here | `docs/agent-runs/phase-14/review-report-k18.md` |
| experiment-engineer | K22 finding 5b, `experiments/manifests/exp-b-burst.json:5` (that manifest is not in `experiments/manifests/` now; the finding is unverified against the current tree) | `review-report-k22.md` |
| infra-engineer | `cleanup.sh` does not carry a serverless Neptune writer (`neptune_capacity_mode`); README wording | `review-report-k31-k32-rereview.md` |
| storage-engineer | K33: the error code is missing from the refusal text when retries wrap the error; `Graph.scala` scaladoc "is exactly"; a stale `LoadService.resolveJob` scaladoc | `review-report-k33.md` |
| infra-engineer | K34: the signer self-test lacks a full POST plus session-token plus `%3A` vector; comments cite the orchestrator's recollection, not the AWS sources; query-string sort by name; a here-string temp file on bash 5.0 or older | `review-report-k34.md` |
| storage-engineer | The `StartLoaderJob` 30 s read timeout is not configurable | `agent-report-storage-engineer-k29-loader-rerun.md` |
| infra-engineer | Emulator support for the K29 prefix-list egress rule is unverified | `review-report-k29.md` |

Decided, no action: the 38 Spark "No Partition Defined for Window" warnings stay (each follows a top-N cut of at most 4000 rows; `docs/agent-runs/phase-14/agent-report-spark-engineer-window-audit.md`); a configured k-core round cap was not chosen (K22).

**Phase 15** (`docs/agent-runs/phase-15/final-report.md` section 7):

- **Graceful shutdown, including the task stop (owner service-engineer).** A stopped ECS task gets no drain. The shutdown hook calls `ApiServer.stop`, which ends in `Bulkhead.stop` (`pool.shutdownNow()`): it interrupts every worker and drops queued work, and the interrupted job gets no terminal write, so it stays RUNNING until the read-time staleness rule marks it abandoned. Recorded cites: `ServiceMain.scala:148-151`, `HttpLayer.scala:284` and `:400-404`, `QueryService.scala:508-514`. Measured in experiment F-api (aws, attempt 2, `run-20261128T033117Z-60cd923344d3`): an outage of 34.0 s at the gateway (36.2 s to the first application `readyz` 200), 4 jobs in flight, 3 SUCCEEDED and 1 abandoned (`docs/agent-runs/phase-15/final-report.md` section 1). No test covers SIGTERM, and `modules/services/README.md` "Known limits" (service-engineer's file, unchanged in Phase 17) has no entry; this is that entry. The incident record, its follow-up table and the preventive test it proposes: [docs/incidents/2026-11-28-f-api-task-stop.md](docs/incidents/2026-11-28-f-api-task-stop.md).
- **Experiment runners (owner experiment-engineer):** `load-tests/async-probe.sh` signs `GET /v1/jobs/{id}` paths that contain a colon without double-encoding it (`:236`, `:353`) and counts stateless polls as pending (`:356-358`); in F-api attempt 2 all 844 job polls returned 403, a colon-path signing hypothesis by elimination, not confirmed. The gate block reaches only `runner.log` (`experiments/runners/api-task-stop.sh:265-277` with `scripts/run-experiment.sh:180-187`). `experiments/runners/queue-scaling.sh` makes one-attempt reads and skips the scale-in wait after a failed purge (`:108-124`, `:156-190`, `:277-285`). Phase 15 summary N2: two test gaps in `experiments/tests/` (`docs/agent-runs/phase-15/review-report-2.md`).
- **ECS `stopTimeout` (owner infra-engineer):** none is set, so the 30 s default applies, and the drain bound that the incident record proposes (about 20 s) depends on it. The API Gateway stage throttle (rate 10, burst 20) was read, not changed.
- **Dead-letter behaviour not shown:** no consumer reads the queues, so the dead-letter path was not exercised (the embedding queue has no consumer module; see Phase 13 above).
- **Phase 15 summary errata (owner documentation-engineer, in the final report):** `experiments/results/phase-15/summary.md` stays frozen, because `experiments/results/phase-16/INPUTS.sha256` pins its sha256 (line 741). Its N1, N3 and N4 corrections and the A10 status (NOT MET, strict basis) are an errata table in [reports/final-report.md](reports/final-report.md); N2 is the test gap above. This departs from the Phase 15 gate disposition G1 ("the summary's A10 row updated to this decision", `docs/agent-runs/phase-15/human-gate.md` lines 80 to 81), because the pin makes an edit of the summary change Phase 16's frozen-input check; the human decided it on 2026-11-29 (P17-H4).
- **Gate items carried from earlier (Phase 15 report, owners not stated there):** the `os_release_label` `ignore_changes`, the rag recommendations for Phase 17, and the 4-minute gap in experiment A's Spark state are open. The `README.md:414` `check.sh` row item is addressed by updating row 1 of 8.3 from the `scripts/check.sh` header (B3 re-checks it).

**Phase 16** (`docs/agent-runs/phase-16/final-report.md` section 8):

- The known defects in the frozen raw outputs are listed in [docs/evaluation.md](docs/evaluation.md) section 10.11 (review A: F3, F4, F5, F6, N1; review B: items 2, 4, 5, 6, 11, 12, 13, 14 to 17 and 20). They are **not fixed**: no script change and no `-v2` folder in Phase 17. Owner experiment-engineer; a fix would write a `-v2` folder (decision Y9).
- One `sbt check` runs the tests twice (`docs/agent-runs/phase-16/logs/phase-16-validation.log`, section 1: lines 2091 to 2944 and 5133 to 5838 of `p16-clean-check.log`). Observation for build-engineer, not fixed; the second pass adds about 19 minutes to the clean-checkout run in that log (first test pass 1271 s, the `check`'s own pass 1169 s).
- The factory counts for phases 16 and 17 are added at the Phase 17 gate (decision Y8).

**Phase 17, Part A review** (`docs/agent-runs/phase-17/review-report-a.md`, `docs/agent-runs/phase-17/orchestrator-notes.md` "Wave A1"). Defects found and not fixed in this phase:

- **API Gateway 30 s integration timeout against `services.query.syncTimeoutMs = 60000`.** The HTTP API's maximum integration timeout is 30 seconds. The verdict, with sources, is [docs/service-limits.md](docs/service-limits.md#api-gateway-30-second-integration-timeout-verdict): refuted for the deployed configuration, because Terraform sets the sync timeout to 25000 ms on the api task (K6). The 60000 default in `scholarchain-defaults.conf` remains a known limit (safe only through that override), and gateway behaviour above 30 s was not exercised. See also [docs/api.md](docs/api.md). Owners if routed: infra-engineer (integration timeout), service-engineer or domain-engineer (the default).
- The CloudWatch dashboard has no EMR-node or ECS-task widget, and its `ScholarChain` application widgets have no publisher (owner infra-engineer).
- A stale "unverified (G7)" comment on `batch.getVectors` (reported by the Part A documentation run; the owner is the owner of the file that holds it, storage-engineer if it is in `modules/storage`; the file was not re-located in this README pass).
- The invalid `Idempotency-Key` error message omits `-` from the allowed characters, although the check allows it (owner service-engineer; [docs/api.md](docs/api.md) section 12 item 3).
- The contract example `query-sync-evidence-not-persisted.response.json` shows `"answer": null` against the code (owner service-engineer; section 12 item 4 of `docs/api.md`).
- `modules/services/README.md` has drifted from the code (job links, the 202 body, "Phase 13 items"); its differences are listed in [docs/api.md](docs/api.md) section 12. The file is service-engineer's and is unchanged.
- `scholarchain-ro` probably lacks `execute-api:Invoke` on the API, so an agent cannot diagnose through the gateway (review finding A-2; `infra/terraform/README.md`: a grant needs a reviewed Terraform change; owner infra-engineer with human IAM approval). The runbook marks those steps as the human's.
- The AP7 steps 3 and 8 need the admin profile exported (Phase 13 N8, review finding A-5; root cause infra-engineer, already recorded). The runbook step that puts a secret value passes it as an argument of the `aws` process (`--secret-string "$V"`), so the value is on that process's command line while it runs (review finding A-11; the command is copied from `infra/terraform/README.md`; owner infra-engineer; a hardening gap only).
- **Spark driver collects (owner spark-engineer, not fixed in Phase 17):** six known limits (the sixth is Spark's default implicit broadcast threshold), listed with their bounds in [docs/spark-driver-collects.md](docs/spark-driver-collects.md#known-limits). No driver action collects a graph table, BFS rows or a path set.

**The guard hooks.** The guard is a lexical filter with 15 recorded known limits and a list of false blocks (for example the `--profile` option of `scripts/run-bounded-pipeline.sh` is blocked for agents, F1): [docs/agents.md](docs/agents.md), "Guard rules and known limits". The permission-prompt backstop holds only in a session that prompts (limit 15, decision J4). Observed in Phase 17 and not worked around: P2 on a read-only `git worktree list`, M1 on a read-only `ls` of the test marker, K1 on a grep regex, an X1 or G1 false block on read-only commands (orchestrator notes "Guard events"); the same classes of block hit this README run (G1 on two read-only command lines, P2 on `git tag`). They are factory-engineer's to review.

## 10. Security

**Secrets model** (`CLAUDE.md`, "Security invariants"; [docs/threat-model.md](docs/threat-model.md)). Secrets come only from AWS Secrets Manager at runtime (the entries `scholarchain/anthropic-api-key` and `scholarchain/voyage-api-key`, read by the ECS tasks; encrypted with AWS-managed KMS keys, decision T5 in `infra/terraform/README.md`), or from approved local placeholders: a `${VAR_NAME}` reference in versioned configuration, or an environment-variable name documented without a value, as in this README. No `.env` file exists, and reads of `.env*` are denied. The values the human types are never put in a file, a plan, a log or a report; the scripts never print a key, a secret value, the budget email or the account number, and `scripts/archive-evidence.sh` replaces the account number with `<account-id>` and fails with nothing copied if a 12-digit number remains.

**Who may touch AWS.** Agents and MCP servers use only the read-only profile `scholarchain-ro`. The admin profile `scholarchain` belongs to the human, who runs every `terraform apply`, deploy, EMR submission, image push and cleanup in a separate terminal. The write scripts refuse inside an agent session (`CLAUDECODE` set) and with the read-only profile. A guard hook (`.claude/hooks/guard-dangerous.sh`, fail-closed) blocks destructive commands (force push, table, bucket, Neptune and S3 Vectors deletion), secret reads, writes outside an agent's path fence, the admin profile, and a Terraform apply or destroy in any form. The guard is a lexical filter with known limits, listed in [docs/agents.md](docs/agents.md); read-only IAM and the permission prompt are the backstops (known limit 15 states when the prompt does not apply). The runtime is protected by the controls in [docs/threat-model.md](docs/threat-model.md): API Gateway IAM authentication, typed errors, allowlisted query operations with parameterized openCypher, untrusted retrieved text, claim verification against an evidence bundle, redacted logs, and bounded executors. Its residual risks are listed there.

**Key-like strings in the repository are fake test values (autograder items K01 and K02).** Six test files hold strings shaped like an API key or an access key (an Anthropic-style key, a Voyage-style key, or an AWS access key), made for the leak and redaction tests: each test plants a fake value in a configuration or an environment, drives the code, and asserts that the value never appears in a log line, a response, an exception message or an evidence record. They are at these places, named by file and line only (the values are deliberately not reproduced here, so that a scanner does not match this README):

- `tests/adversarial/Q15Support.scala:77`
- `tests/integration/LogRedactionHttpSpec.scala:32`
- `modules/rag/src/test/scala/org/scholarchain/rag/ReadinessSpec.scala:10`
- `modules/services/src/test/scala/org/scholarchain/services/AuthHealthSpec.scala:517`
- `modules/rag/src/test/scala/org/scholarchain/rag/LlmSpec.scala:75`
- `modules/rag/src/test/scala/org/scholarchain/rag/LlmTimeoutSpec.scala:51`
- their archived copies in the phase records, for example `docs/agent-runs/phase-09/diff-tests.patch:2579` and the Phase 10 and Phase 11 patches and reports (the same lines inside diffs).

Found by the Part B final review's tree scan, and also fake or public, listed here for the same reason (found after the first six, by `docs/agent-runs/phase-17/review-report.md`, Part B check 8):

- A Voyage-style fake sentinel for the leak test at `tests/adversarial/Q15Support.scala:80`, with its archived copy at `docs/agent-runs/phase-09/diff-tests.patch:2582`.
- A Voyage-style fake value that the test asserts must never appear, at `modules/rag/src/test/scala/org/scholarchain/rag/ReadinessSpec.scala:11`, with its archived copy at `docs/agent-runs/phase-10/diff-rag.patch:2106`.
- A Voyage-style fake value next to the Anthropic-style one at line 517, at `modules/services/src/test/scala/org/scholarchain/services/AuthHealthSpec.scala:518`, with its archived copy at `docs/agent-runs/phase-10/diff-services.patch:5048` (found by `docs/agent-runs/phase-17/review-report-2.md`, Part A finding 4).
- The public AWS Signature Version 4 documentation example secret, used by the signer self-test, at `scripts/smoke-test.sh:168`. It is the example in AWS's own documentation, not a credential.

No real key was committed. The evidence is the orchestrator's key scan of 2026-11-29 ("Orchestrator key scan for K01/K02" in `docs/agent-runs/phase-17/orchestrator-notes.md`): a read-only search of the patch text of all 136 commits of `git rev-list --all` (only short prefixes were printed) found the Anthropic-style key prefix only in three fake forms (9 occurrences in all, each a sentinel word such as the ones the tests use) and the AWS access-key prefixes only in one fake form (4 occurrences). In the tree at `7fb89aa` those are the test fixtures above and the archived diffs of them, and no other match exists in the history. **What the scan did not cover:** the orchestrator's history scan covered only the Anthropic-style and AWS access-key forms (the prefixes are not written here), so it did not see the Voyage-style values and the documentation example above; the Part B review's tree scan covered more patterns (`docs/agent-runs/phase-17/review-report.md`, Part B check 8) and found only the items listed here and other known placeholders, and it did not scan git-ignored paths. Also not covered: other key formats in the history, files that are untracked or ignored by Git (the scan read committed history only), places outside Git (shell history, the clouds' consoles, session transcripts; the Phase 14 report discloses account-number exposures in transcripts, none in repository files), and strings that are not shaped like the prefixes searched. The final reviewer (wave B3) scans the whole tree for keys and account IDs again.

## 11. Replay record: who ran which command

Rule (course specification, and the Phase 17 work order, Z4): a command is documented as working only if it was replayed, or it is marked not replayed with its evidence. "B2" is wave B2 of Phase 17, 2026-11-29, in which documentation-engineer replays the local commands below and saves each output under `docs/agent-runs/phase-17/logs/replay/` (the human copies the logs there at the gate). Rows L10, L11, L13, L15 and L16 were replayed in wave B1-fill (same day; logs named `L10-...` to `L16-...` in the same folder), after B2 had not replayed them. The B2 `check.sh` and `package.sh` runs were made on a tree dirty with document edits only (parallel edits; `package.sh` needed `--allow-dirty`), at code commit `7fb89aa`. The results are in the table. AWS commands are never replayed by an agent (decision F); each is documented from the human's run, with the record file and date.

**Local commands** (label: local or fixture):

| # | Command | Where in this README | Replayed by | Result |
|---|---|---|---|---|
| L1 | `sbt fmt` | 2 | Not replayed: it rewrites sources. Evidence: the `scalafmtCheckAll` gate inside `sbt check` (L3) | not replayed |
| L2 | `sbt Test/compile` | 2 | documentation-engineer, B2, 2026-11-29 | Not replayed as a separate command. It is the `Test/compile` step inside `check.sh` (L7), which passed ([25-check.log](docs/agent-runs/phase-17/logs/replay/25-check.log)) |
| L3 | `sbt check` | 2 | documentation-engineer, B2, 2026-11-29; and test-engineer, B3, `sbt clean check` in a clean copy of `7fb89aa` | Not run as a bare command; it ran as gate 5 of `check.sh` (L7): PASS, sbt `Total time` printed as 1105 s and then 1094 s, `Test marker updated after 9 passing test tasks`. Per-project "Passed: Total" 57, 360, 450 (Ignored 1), 212, 463, 123, 534, 201, 375 (and 50, Ignored 1, in the `contractTests` block; the nine counts appear twice because `markTestRun` reruns every project's tests), all Failed 0 and Errors 0 ([25-check.log](docs/agent-runs/phase-17/logs/replay/25-check.log)). Clean checkout (test-engineer, B3, label: local; [clean-checkout-check.log](docs/agent-runs/phase-17/logs/clean-checkout-check.log), [report](docs/agent-runs/phase-17/agent-report-test-engineer-b3t.md)): `sbt -batch clean check` once in a `git archive` copy of `7fb89aa`, 2026-11-29 19:12:34Z to 19:54:18Z, exit 0, final line `[success] Total time: 1156 s (0:19:16.0)`; scalafmt check passed; no `[error]` lines; nine test tasks, one pass: 2,775 tests, of which 2,767 passed, 8 skipped and 1 ignored, 0 failed, 0 errors (the passed counts 448 and 457 are test-engineer's report lines 25 and 27; test-engineer's own sum of the printed lines, counted as in Phase 16); contract tests 50 passed, 0 failed, 1 ignored (`AwsStoresContractSuite` ignored, so no live AWS path ran); `Test marker updated after 9 passing test tasks`; the test task runs twice, about 19 minutes per pass. Equal to the Phase 16 clean checkout of `062bc7b` line for line. The summary lines print no project names, so no count is attributed to a project. Recorded: Phase 15 gate and `docs/agent-runs/phase-16/logs/p16-clean-check.log` (2,775 tests in all, 0 failed) |
| L4 | `sbt packageJobs` | 2 | documentation-engineer, B2 | Ran inside `package.sh` (L5), PASS. Jars: `scholarchain-hadoop-0.1.0-SNAPSHOT.jar` (sha256 `dc5a22c4...00119df`), `scholarchain-entity-resolution-0.1.0-SNAPSHOT.jar` (`a20af84a...cfa88b`), `scholarchain-spark-0.1.0-SNAPSHOT.jar` (`9b1629b30a0e...8381e156f`); the sums reflect the dirty tree ([16-package.log](docs/agent-runs/phase-17/logs/replay/16-package.log)) |
| L5 | `sbt dockerLocal`, `bash scripts/package.sh` | 2, 8.3 | documentation-engineer, B2 (Docker was running) | `bash scripts/package.sh --allow-dirty` exit 0, 31 s, `RESULT: PASS package record written (nothing was pushed)`, tree `dirty`; image `scholarchain/services:7fb89aa58ad7`, local image ID `sha256:50b2bf83813dd3da06ca1e29059ba8289db3188571b85bdc25d2bd644d34523a`. The `--allow-dirty` flag is a deviation (parallel document edits). Only local images; nothing was pushed ([16-package.log](docs/agent-runs/phase-17/logs/replay/16-package.log)) |
| L6 | `python3 -B datasets/scripts/validate_manifest.py` | 2 | documentation-engineer, B2 | Exit 0, `OK: manifest valid. datasets=4 samples=5 shared_dois=5 shared_orcids=6` ([15-validate-manifest.log](docs/agent-runs/phase-17/logs/replay/15-validate-manifest.log)) |
| L7 | `bash scripts/check.sh` | 2, 8.3 | documentation-engineer, B2 (it runs `sbt check` as gate 5; B2 holds the only sbt process) | Exit 0, 2315 s (38.6 min), `RESULT: PASS every gate passed`; gates 1 agent-system, 2 shell, 3 terraform, 4 schemas and 5 sbt-check all PASS. Hook tests 675 total, 672 pass, 0 fail, 3 open. `Q15ModelOutputSpec` 16 tests, 0 failed. The tests run twice: the `test` pass, then the second full pass that `markTestRun` runs (the `contractTests` block between them is a separate 50-test `testOnly`). Tree dirty with document edits only; code commit `7fb89aa` ([25-check.log](docs/agent-runs/phase-17/logs/replay/25-check.log)). Recorded earlier: `docs/agent-runs/phase-13/logs/r1-check.log` |
| L8 | `.claude/hooks/validate-agent-files.sh` | 4 step 6 | documentation-engineer, B2 | Exit 0, `validate-agent-files: OK (18 agents, 5 commands, matrix rows 18, hook test cases 675)` ([12-validate-agent-files.log](docs/agent-runs/phase-17/logs/replay/12-validate-agent-files.log)) |
| L9 | `python3 -I .claude/hooks/tests/run-hook-tests.py` | 4 step 6 | documentation-engineer, B2 (run as `python3 .claude/hooks/tests/run-hook-tests.py`, without `-I`) | Exit 0, 85 s, `TOTAL 675  PASS 672  FAIL 0  OPEN 3  STALE 0`; the 3 OPEN cases are `HK2-O01` to `HK2-O03` (known limits 8 and 9) ([13-hook-tests.log](docs/agent-runs/phase-17/logs/replay/13-hook-tests.log)). The `-I` form was replayed only with `-k G-015` (L10) |
| L10 | `python3 -I .claude/hooks/tests/run-hook-tests.py -k G-015 --stderr -v` | 4 step 6 | documentation-engineer, B1-fill, 2026-11-29 | Exit 0, `PASS  G-015 ... exp=2 got=2 P1`, `TOTAL 1  PASS 1  FAIL 0  OPEN 0  STALE 0` ([L10-g015.log](docs/agent-runs/phase-17/logs/replay/L10-g015.log)) |
| L11 | `terraform fmt -check -recursive infra/terraform`; `terraform -chdir=... init -backend=false`; `terraform -chdir=... validate` (three roots) | 8.1 | documentation-engineer, B1-fill, 2026-11-29 (literal form; Terraform v1.17.1); and gate 3 of the B2 `check.sh` run | `fmt -check` exit 0; `init -backend=false` exit 0 and `validate` exit 0 (`Success! The configuration is valid.`) in `envs/course`, `bootstrap` and `envs/emulator` ([L11-terraform.log](docs/agent-runs/phase-17/logs/replay/L11-terraform.log)). Gate 3 of B2 also ran `terraform test`: 5 passed (`modules/emr`) and 4 passed (`envs/course`), 0 failed |
| L12 | `ServiceMain --store fixture` with `SCHOLARCHAIN_SERVICES_*`, then `bash scripts/smoke-test.sh --local http://127.0.0.1:18080` | 2 | documentation-engineer, B2 (as a host process from the packaged jar, with the settings of section 2) | `RESULT: PASS all smoke checks passed`, 6 of 6, exit 0 ([24-smoke-local.log](docs/agent-runs/phase-17/logs/replay/24-smoke-local.log), service [23-service-run.log](docs/agent-runs/phase-17/logs/replay/23-service-run.log)). **Not replayed as written:** the `sbt ... ServiceMain` form with only the three `SCHOLARCHAIN_SERVICES_*` variables (about 15 more settings are needed), and the image alone (needs `--root`). Negative result kept: the container on Docker Desktop for WSL, smoke test `RESULT: FAIL 6 smoke check(s) failed`, exit 1 ([22-smoke-local.log](docs/agent-runs/phase-17/logs/replay/22-smoke-local.log)) |
| L13 | `curl ... /v1/query -d @modules/services/src/test/resources/contracts/query-sync.request.json` against the fixture service | 8.5 | documentation-engineer, B1-fill, 2026-11-29 | HTTP 200, `state` `SUCCEEDED`, `answerStatus` `VERIFIED`; the service was stopped afterwards and `/healthz` no longer answered ([L13-curl.log](docs/agent-runs/phase-17/logs/replay/L13-curl.log)) |
| L14 | `bash scripts/NAME.sh --help` for each script | 8.3, 8.8 | documentation-engineer, B2 | Eleven scripts (`check`, `package`, `plan`, `deploy`, `smoke-test`, `run-bounded-pipeline`, `run-experiment`, `archive-evidence`, `cleanup`, `rollback`, `emulator-check`): each exit 0 and printed its usage (for `emulator-check.sh`, its header text), logs `01-help-check.log` to `11-help-emulator-check.log` in [docs/agent-runs/phase-17/logs/replay/](docs/agent-runs/phase-17/logs/replay/). B2 also ran `bash scripts/smoke-test.sh --self-test`: exit 0, `RESULT: PASS signer self-test` (the botocore cross-check was skipped, botocore not importable; [14-smoke-self-test.log](docs/agent-runs/phase-17/logs/replay/14-smoke-self-test.log)) |
| L15 | `bash scripts/run-experiment.sh --manifest experiments/manifests/NAME.json --check-only`; `python3 -B -I experiments/scripts/validate_manifests.py` | 8.6 | documentation-engineer, B1-fill, 2026-11-29 (manifest `exp-b-scale-2core.json`) | **Refused:** `RESULT: REFUSED the tree is dirty (tracked changes or untracked files): commit or clean it`, exit 2, because the document edits of Phase 17 were not committed (the script checks Git state before it reads the manifest keys; [L15-check-only.log](docs/agent-runs/phase-17/logs/replay/L15-check-only.log)). The refusal is the result; the success path of `--check-only` was not replayed. The validator ran: exit 0, `RESULT: PASS 10 manifest(s) valid`, `sum of hard ceilings: 20.50 USD (total ceiling 25 USD)` ([L15b-validate-manifests.log](docs/agent-runs/phase-17/logs/replay/L15b-validate-manifests.log)) |
| L16 | the first `git diff --stat` command of section 5 (Phase 01 commit to Phase 02 commit, excluding `docs/agent-runs`) | 5 | documentation-engineer, B1-fill, 2026-11-29 (the other Phase 02 replay lines need a replay branch and a Claude Code session: not replayed) | Exit 0; 7 files changed, 451 insertions, identical to the block in section 5 ([L16-gitdiffstat.log](docs/agent-runs/phase-17/logs/replay/L16-gitdiffstat.log)) |
| L17 | `python3 -B experiments/evaluation/regenerate.py <label> --against sha256sums` | 8.6 | Not replayed by documentation-engineer. Observed by the orchestrator in Phase 16 (`docs/evaluation.md` section 8.2; `docs/agent-runs/phase-16/logs/phase-16-validation.log`) | not replayed |
| L18 | `bash modules/hadoop/scripts/run-tier-chain.sh ...` and the entity-resolution and Spark `runMain` commands | 2 | Not replayed: they need `datasets/raw/` (the DBLP dump). Evidence: `docs/agent-runs/phase-04/`, `phase-05/`, `phase-06/` | not replayed |
| L19 | `claude`, `/status`, `/agents`, `/hooks`, `/mcp` | 4 steps 4 and 5 | Not replayed: an agent session cannot start Claude Code (the guard blocks it, class X1). The version in section 6 was observed by the human on 2026-11-20 | not replayed |
| L20 | Link check of this README and `docs/deliverables.md` | 12 | documentation-engineer: B1-a on the two files before hand-off (every relative link resolves; anchors match headings); B1-fill on all documents, 2026-11-29 (`docs/agent-runs/phase-17/logs/link-check.log`, copied there by the human from the scratch log) | B1-a: see the report of that wave. B1-fill: 13 files (README, `docs/*.md` including `docs/agents.md` read-only, final report), 1,257 relative links, 1,190 resolved, 0 broken, 67 expected later (targets under `docs/agent-runs/phase-17/logs/` and `reports/releases/release-manifest.json`; at the time of this fix-up every one of those targets exists, checked with `ls`, except `review-report-3.md`, `human-gate.md` and `commit.txt` of `docs/agent-runs/phase-17/`, which come later); every anchor was matched against the target's headings with GitHub slug rules |

**AWS commands** (label: aws; run by the human, with the admin profile unless the table says `scholarchain-ro`; not replayed by any agent):

| # | Command | Run by, date | Record |
|---|---|---|---|
| A1 | `AWS_PROFILE=scholarchain-ro bash scripts/plan.sh ...` (read-only plan) | the human, 2026-11-23 to 2026-11-28; the sha256 of each plan was recomputed by the orchestrator | [reports/deployments/2026-11-23-course.md](reports/deployments/2026-11-23-course.md) "Plans"; [docs/agent-runs/phase-14/human-approvals.md](docs/agent-runs/phase-14/human-approvals.md); [docs/agent-runs/phase-15/human-approvals.md](docs/agent-runs/phase-15/human-approvals.md) |
| A2 | `terraform apply` of the bootstrap stack (once) | the human, 2026-11-19 | [docs/agent-runs/phase-12/human-gate.md](docs/agent-runs/phase-12/human-gate.md), "What was applied" |
| A3 | `AWS_PROFILE=scholarchain bash scripts/deploy.sh --plan-record ... --approved-sha256 ... [--no-push] [--smoke-health-only]` | the human, Phase 14 (2026-11-23 to 2026-11-25) and Phase 15 (2026-11-26 to 2026-11-28); the toggles-off deploy on 2026-11-28 destroyed the runtime stack | the deployment report; `docs/agent-runs/phase-14/evidence/phase-14-close/records/deploy-record.json`; `docs/agent-runs/phase-15/evidence/p15-w2-records/experiments/deploy-record.json` |
| A4 | `bash scripts/package.sh` | the human, before each deploy | `docs/agent-runs/phase-14/evidence/phase-14-close/records/package-record.json` |
| A5 | `bash scripts/run-bounded-pipeline.sh --upload-only`, then `--profile dblp-only --slice tier-small ...` (and `tier-tiny`) | the human, run 8 on 2026-11-24 to 25; Phase 15 windows on 2026-11-26 and 2026-11-27 | `docs/agent-runs/phase-14/evidence/phase-14-close/records/pipeline-record.json`, `upload-record.json`; Phase 15 run folders under `docs/agent-runs/phase-15/evidence/` |
| A6 | the Neptune and DynamoDB loader task and the embedding task (one-off ECS tasks) | the human, 2026-11-25 (Phase 14) and 2026-11-27 (Phase 15) | `docs/agent-runs/phase-14/final-report.md` section 2; `docs/agent-runs/phase-15/runbook-window2.md` step 5 |
| A7 | `AWS_PROFILE=scholarchain bash scripts/smoke-test.sh --aws URL` | the human, 2026-11-25T22:51:39Z (PASS, 6 of 6) and the Phase 15 demo smokes | `docs/agent-runs/phase-14/evidence/phase-14-close/records/smoke-record.json`; `docs/agent-runs/phase-15/evidence/p15-w2-records/experiments/demo-p15-w2-*/smoke-record.json` |
| A8 | `AWS_PROFILE=scholarchain bash scripts/run-experiment.sh --manifest ... --approved-ceiling-usd N` for A, B (2 and 4 core), C, D, E (2 repeats), F-api | the human, 2026-11-26 to 2026-11-28 | `experiments/results/phase-15/`; runbooks `runbook-window1.md`, `runbook-window2.md` |
| A9 | `bash scripts/archive-evidence.sh --phase NN --label LABEL ...` | the human, at the close of Phases 14 and 15 | `docs/agent-runs/phase-14/evidence/phase-14-close/archive-record.json`; `docs/agent-runs/phase-15/evidence/*/archive-record.json` |
| A10 | `scripts/cleanup.sh --list-only` (rehearsal) and `--yes-destroy-course` (final cleanup) | the human, 2026-11-29 | [rehearsal log](docs/agent-runs/phase-17/logs/cleanup-rehearsal.log) (RESULT: PASS list only); [final cleanup log](docs/agent-runs/phase-17/logs/cleanup-final.log) (RESULT: PASS); inventories [before](docs/agent-runs/phase-17/logs/cleanup/inventory-before.txt) and [after](docs/agent-runs/phase-17/logs/cleanup/inventory-after.txt). Cost: A10 NOT MET on the strict basis ($51.82; section 9) |
| A11 | `scripts/rollback.sh` | never run: no rollback was needed | `reports/deployments/2026-11-23-course.md`, "Rollback" |
| A12 | the secret puts (`aws secretsmanager put-secret-value`) | the human; the date is not stated in the records read for this README | `infra/terraform/README.md`, "Human steps" 6 (the values are never recorded) |

**Commands changed or added in this README relative to its Phase 07 text**, so that B2 and the reviewer can replay exactly these: (1) the `plan.sh` row (three added options; `--require-clean` for a deployable plan); (2) the `smoke-test.sh` row (`--self-test`; the in-script signer replaces `curl --aws-sigv4`); (3) "Eleven EMR steps" corrected to twelve; (4) the Terraform commands of 8.1 (the explicit `-chdir` lines are new, derived from the `check.sh` header; the plan lines are from `infra/terraform/README.md` "Human steps"); (5) the fixture `ServiceMain` and `smoke-test.sh --local` pair and the `curl` line of 8.5 (new, from `modules/services/README.md` and the contract files); (6) the experiment E command now names the 2-repeat manifest that ran; (7) the cleanup sequence of 8.7 (assembled from the `cleanup.sh` header); (8) the bounded-cloud-sample block of 8.4 (assembled from rows 2 to 7 of 8.3 and the Phase 14 records, not a command that was run as one block). No other command text was changed, and no verified error was found in an unchanged command.

## 12. Deliverable index and submission checklist

The deliverable index, D01 to D20 of the course specification, with each deliverable's files, its evidence and its status (delivered, partly delivered or not delivered, with the reason), is [docs/deliverables.md](docs/deliverables.md). It also lists the agent-run evidence of phases 00 to 17 file by file. A short form:

| ID | Deliverable | Where | Status (see the index for the reason) |
|---|---|---|---|
| D01 | Private Git repository | https://github.com/majorandres/scholarchain; tag v1.0 | pending the human |
| D02 | Agentic constitution | [CLAUDE.md](CLAUDE.md), [docs/agents.md](docs/agents.md), `.claude/`, [.mcp.json](.mcp.json); sections 3 and 4 | delivered |
| D03 | Agent run evidence | [docs/agent-runs/](docs/agent-runs/README.md) | delivered through Phase 16; Phase 17 gate pending |
| D04 | Deterministic build | `build.sbt`, `project/`, `.scalafmt.conf`; section 2 | delivered |
| D05 | Dataset package | [datasets/](datasets/README.md) | delivered |
| D06 to D11 | Hadoop, entity resolution, Spark, storage, runtime, microservices | `modules/hadoop`, `modules/entity-resolution`, `modules/spark`, `modules/storage`, `modules/rag`, `modules/services` (each with a README) | delivered; see the index for gaps. D11, deployed units: two ECS services ran (`api` with the query, evidence and graph route groups, and the queue-scaled `worker-service`) and two task definitions (`loader`, the embedding `worker`) ran as one-off tasks, from three ECR repositories; splitting the route groups into separate services (`ServiceMain --groups`) was not deployed. Whether this meets the baseline "at least three independently deployable runtime services" is the human's judgment ([docs/deliverables.md](docs/deliverables.md) D11) |
| D12 | Terraform package | [infra/terraform/](infra/terraform/README.md); section 8.1 | partly delivered: no security-scan results |
| D13 | Reproducibility automation | `scripts/`; section 8 | delivered; no CI workflow |
| D14 | Deployment package | [reports/deployments/2026-11-23-course.md](reports/deployments/2026-11-23-course.md); [reports/releases/release-manifest.json](reports/releases/release-manifest.json) | delivered; the manifest's `fieldsWithoutRecord` array and the final report list its gaps (the images no longer exist after the final cleanup) |
| D15 | Experiment package | `experiments/`, `load-tests/`, [experiments/results/](experiments/results/phase-15/derived/tables.md) | delivered; experiments not run are listed in 8.6 |
| D16 | Evaluation package | [docs/evaluation.md](docs/evaluation.md) | delivered |
| D17 | Documentation package | this README and [docs/](docs/deliverables.md) | delivered |
| D18 | Final report | [reports/final-report.md](reports/final-report.md) | delivered in Phase 17 |
| D19 | Demonstration video | https://youtu.be/WXBWYnAM2uk | pending the human |
| D20 | Cleanup evidence | [inventory-before.txt](docs/agent-runs/phase-17/logs/cleanup/inventory-before.txt), [inventory-after.txt](docs/agent-runs/phase-17/logs/cleanup/inventory-after.txt), [post-cleanup-check.log](docs/agent-runs/phase-17/logs/cleanup/post-cleanup-check.log) | delivered as records (the human's run, 2026-11-29) |

**Submission logistics** (the course specification's list; each item is linked, or marked):

| Item | Where |
|---|---|
| URL of the private repository | https://github.com/majorandres/scholarchain |
| Final tag and commit SHA created before the deadline | v1.0. Code commit `7fb89aa`; the release manifest names it ([reports/releases/release-manifest.json](reports/releases/release-manifest.json)) |
| Every agent definition under `.claude/agents/` | [.claude/agents/](.claude/agents/) (18 files, section 3) |
| `CLAUDE.md`, `docs/agents.md`, `.claude/settings.json`, all hooks, all project commands, `.mcp.json`, no secret values | [CLAUDE.md](CLAUDE.md), [docs/agents.md](docs/agents.md), [.claude/settings.json](.claude/settings.json), [.claude/hooks/](.claude/hooks/), [.claude/commands/](.claude/commands/), [.mcp.json](.mcp.json) |
| "Reproducing the agentic workflow" instructions | section 4 (start Claude Code, validate, invoke each agent through the orchestrator, replay a bounded phase) and section 5 (Phase 02 replay, with the comparison against the archived run) |
| Phase prompts, agent reports, test reports, review reports, human gates, repair records, accepted commit hashes | [docs/agent-runs/](docs/agent-runs/README.md); the per-phase file list is in [docs/deliverables.md](docs/deliverables.md) |
| Link to the demonstration video | https://youtu.be/WXBWYnAM2uk |
| Link to the deployed application | not available (section 1: destroyed on 2026-11-28) |
| Link to the final report | [reports/final-report.md](reports/final-report.md) |
| Link to archived experiment results | [experiments/results/phase-15/](experiments/results/phase-15/derived/tables.md), [experiments/results/phase-16/](experiments/results/phase-16/SHA256SUMS), [docs/agent-runs/phase-15/evidence/](docs/agent-runs/phase-15/evidence/) |
| Resource inventory and planned cleanup date | cleanup done 2026-11-29 (8.7); inventories [before](docs/agent-runs/phase-17/logs/cleanup/inventory-before.txt) and [after](docs/agent-runs/phase-17/logs/cleanup/inventory-after.txt) |
| Any instructor-approved deviations | [docs/agent-runs/instructor-approval-2026-11-19.md](docs/agent-runs/instructor-approval-2026-11-19.md) (A1 to A11); the Scala 2.12 split ([CLAUDE.md](CLAUDE.md) "Version compatibility"). **Deadline:** the specification says Wednesday 2026-11-25 23:00 CST; the deadline for this submission is Monday 2026-11-30 20:00 CST, because the instructor announced an extension (a Teams announcement). The repository holds the human's relay of it, not the instructor's own text: `docs/agent-runs/phase-14/decisions.md` lines 618 to 622 (K28, 2026-11-24: "the instructor extended the deadline to Mon Nov 30, 8:00 PM CST"), `docs/agent-runs/phase-14/final-report.md` line 66 and `reports/deployments/2026-11-23-course.md` line 78. No screenshot is added (the human's decision P17-H5) |
