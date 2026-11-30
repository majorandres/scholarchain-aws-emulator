# AWS Emulator root (github.com/aws/aws-emulator; course bonus, decision T14, I-2). Same modules as
# envs/course, local state, both toggles off (the toggled resources are simply not present here),
# and only the modules the emulator is assumed to support: foundation, network (no NAT), data lake,
# DynamoDB, SQS, ECR, IAM with Secrets Manager containers, observability, and Step Functions.
# Emulator bonus (2026-11-30): S3 Vectors added after AWS Emulator 1.0.828's fidelity scores showed
# it supported (204 of 228 fidelity tests pass; PutVectors and QueryVectors all pass).
# Still left out: Neptune (its data-plane API passes 0 of 34 fidelity tests), EMR, the runtime
# compute and ingress module, and the budget and CloudTrail module.
#
# The emulator endpoint is a fixed local address, held in var.emulator_endpoint (this root only; no
# module carries an endpoint). Credentials come from the environment (AWS_SHARED_CREDENTIALS_FILE
# and AWS_CONFIG_FILE, or key variables; see scripts/emulator-check.sh) and the self-signed
# certificate from AWS_CA_BUNDLE. The provider never asks a real account: every service call goes
# to the emulator endpoint, real-account validation and metadata lookups are skipped, and the
# provider is restricted to the emulator's account ID.

provider "aws" {
  region              = var.region
  allowed_account_ids = [var.emulator_account_id]

  s3_use_path_style           = true # the emulator needs path-style S3 (127.0.0.1 has no bucket subdomains)
  skip_metadata_api_check     = true
  skip_credentials_validation = true
  skip_region_validation      = true

  endpoints {
    cloudwatch     = var.emulator_endpoint
    cloudwatchlogs = var.emulator_endpoint
    dynamodb       = var.emulator_endpoint
    ec2            = var.emulator_endpoint
    ecr            = var.emulator_endpoint
    iam            = var.emulator_endpoint
    s3             = var.emulator_endpoint
    s3vectors      = var.emulator_endpoint
    secretsmanager = var.emulator_endpoint
    sfn            = var.emulator_endpoint
    sqs            = var.emulator_endpoint
    sts            = var.emulator_endpoint
  }

  default_tags {
    tags = {
      course      = var.course
      project     = var.project
      environment = var.environment
      owner       = var.owner
      expiration  = var.expiration_date
    }
  }
}

data "aws_caller_identity" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  account_id       = data.aws_caller_identity.current.account_id
  azs              = slice(data.aws_availability_zones.available.names, 0, 2)
  log_group_prefix = "/${module.foundation.name_prefix}"
}

module "foundation" {
  source = "../../modules/foundation"

  project         = var.project
  course          = var.course
  environment     = var.environment
  owner           = var.owner
  expiration_date = var.expiration_date
}

module "network" {
  source = "../../modules/network"

  name_prefix = module.foundation.name_prefix
  region      = var.region
  azs         = local.azs
  nat_enabled = false
}

module "data_lake" {
  source = "../../modules/data_lake"

  name_prefix   = module.foundation.name_prefix
  bucket_suffix = local.account_id
  region        = var.region
  account_id    = local.account_id
  cleanup_mode  = true # the emulator holds throwaway data
}

module "s3_vectors" {
  source = "../../modules/s3_vectors"

  name_prefix   = module.foundation.name_prefix
  bucket_suffix = local.account_id
  dimension     = 1024 # voyage-4-lite, as in envs/course (decision T9)
  cleanup_mode  = true # the emulator holds throwaway data
}

module "dynamodb" {
  source = "../../modules/dynamodb"

  name_prefix = module.foundation.name_prefix
}

module "messaging" {
  source = "../../modules/messaging"

  name_prefix = module.foundation.name_prefix
}

module "ecr" {
  source = "../../modules/ecr"

  name_prefix  = module.foundation.name_prefix
  cleanup_mode = true
}

module "iam" {
  source = "../../modules/iam"

  name_prefix         = module.foundation.name_prefix
  region              = var.region
  account_id          = local.account_id
  bucket_arns         = module.data_lake.bucket_arns
  table_arns          = module.dynamodb.table_arns
  vector_index_arns   = module.s3_vectors.index_arns
  queue_arns          = module.messaging.queue_arns
  ecr_repository_arns = module.ecr.repository_arns
  log_group_prefix    = local.log_group_prefix
  cleanup_mode        = true
}

module "observability" {
  source = "../../modules/observability"

  name_prefix                = module.foundation.name_prefix
  region                     = var.region
  log_group_prefix           = local.log_group_prefix
  dlq_names                  = module.messaging.dlq_names
  api_service_name           = "api"
  ecs_cluster_name           = "${module.foundation.name_prefix}-cluster"
  neptune_cluster_identifier = "${module.foundation.name_prefix}-graph"
}

module "workflow" {
  source = "../../modules/workflow"

  name_prefix   = module.foundation.name_prefix
  sfn_role_arn  = module.iam.sfn_role_arn
  log_group_arn = module.observability.sfn_log_group_arn
}
