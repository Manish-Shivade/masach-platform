terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "masach-terraform-state"
    key            = "staging/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "masach-terraform-locks"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "masach-platform"
      Environment = var.environment
      ManagedBy   = "Terraform"
      Owner       = "Masach-OPS"
      Milestone   = "1-AWS-Landing-Zone"
    }
  }
}

# ─────────────────────────────────────────────
# Milestone 1: AWS Staging Landing Zone
# ─────────────────────────────────────────────

# KMS key for CloudWatch Logs (VPC Flow Logs, WAF logs, Redis logs)
module "kms_logs" {
  source = "../../modules/kms"

  project            = var.project
  environment        = var.environment
  purpose            = "logs"
  service_principals = ["logs.${var.aws_region}.amazonaws.com"]
}

# VPC Module
module "vpc" {
  source = "../../modules/vpc"

  project               = var.project
  environment           = var.environment
  vpc_cidr              = var.vpc_cidr
  azs                   = var.availability_zones
  public_subnets        = var.public_subnet_cidrs
  private_subnets       = var.private_subnet_cidrs
  flow_logs_kms_key_arn = module.kms_logs.key_arn
}

# Security Groups Module
module "security" {
  source = "../../modules/security"

  project     = var.project
  environment = var.environment
  vpc_id      = module.vpc.vpc_id
}

# IAM Module
module "iam" {
  source = "../../modules/iam"

  project                = var.project
  environment            = var.environment
  ecr_repository_arn     = module.ecr.repository_arn
  s3_kms_key_arn         = module.kms_s3.key_arn
  ecr_kms_key_arn        = module.kms_ecr.key_arn
  monitoring_kms_key_arn = module.kms_monitoring.key_arn
}

# WAFv2 Module (protects the ALB)
module "waf" {
  source = "../../modules/waf"

  project     = var.project
  environment = var.environment
  kms_key_arn = module.kms_logs.key_arn
}

# ALB Module
module "alb" {
  source = "../../modules/alb"

  project           = var.project
  environment       = var.environment
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_id
  certificate_arn   = var.acm_certificate_arn
  waf_acl_arn       = module.waf.web_acl_arn
}

# KMS key for EC2 root EBS volumes
module "kms_ebs" {
  source = "../../modules/kms"

  project                        = var.project
  environment                    = var.environment
  purpose                        = "ebs"
  allow_autoscaling_service_role = true
}

# EC2 / ASG Module
module "ec2" {
  source = "../../modules/ec2"

  project                           = var.project
  environment                       = var.environment
  vpc_id                            = module.vpc.vpc_id
  private_subnet_ids                = module.vpc.private_subnet_ids
  web_sg_id                         = module.security.web_sg_id
  instance_profile_arn              = module.iam.instance_profile_arn
  target_group_arn                  = module.alb.target_group_arn
  ebs_kms_key_arn                   = module.kms_ebs.key_arn
  cloudwatch_agent_config_parameter = module.monitoring.cloudwatch_agent_config_parameter_name
  instance_type                     = var.instance_type
  min_size                          = var.asg_min_size
  max_size                          = var.asg_max_size
  desired_capacity                  = var.asg_desired_capacity
  ami_id                            = var.ami_id

  # Wait for NAT gateways, private route tables, S3 endpoint, and SG egress
  # rules before launching instances; referencing subnet/SG IDs alone does not.
  depends_on = [
    module.vpc,
    module.security,
  ]
}

# KMS key for RDS storage and Performance Insights
module "kms_rds" {
  source = "../../modules/kms"

  project     = var.project
  environment = var.environment
  purpose     = "rds"
}

# RDS Module
module "rds" {
  source = "../../modules/rds"

  project            = var.project
  environment        = var.environment
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  db_sg_id           = module.security.db_sg_id
  db_name            = var.db_name
  db_username        = var.db_username
  db_password        = var.db_password
  instance_class     = var.db_instance_class
  engine_version     = var.db_engine_version
  multi_az           = var.db_multi_az
  backup_retention   = var.db_backup_retention_days
  kms_key_arn        = module.kms_rds.key_arn
}

# KMS key for ElastiCache Redis
module "kms_cache" {
  source = "../../modules/kms"

  project     = var.project
  environment = var.environment
  purpose     = "cache"
}

# ElastiCache Redis Module
module "elasticache" {
  source = "../../modules/elasticache"

  project                  = var.project
  environment              = var.environment
  private_subnet_ids       = module.vpc.private_subnet_ids
  cache_sg_id              = module.security.cache_sg_id
  kms_key_arn              = module.kms_cache.key_arn
  logs_kms_key_arn         = module.kms_logs.key_arn
  auth_token               = var.redis_auth_token
  node_type                = var.redis_node_type
  engine_version           = var.redis_engine_version
  num_cache_clusters       = var.redis_num_cache_clusters
  snapshot_retention_limit = var.redis_snapshot_retention_days
}

# KMS key for S3 data
module "kms_s3" {
  source = "../../modules/kms"

  project     = var.project
  environment = var.environment
  purpose     = "s3"
}

# S3 Module (assets + backups; shared Terraform state backend is managed by prod)
module "s3" {
  source = "../../modules/s3"

  project           = var.project
  environment       = var.environment
  kms_key_arn       = module.kms_s3.key_arn
  create_tf_backend = false
}

# KMS key for ECR container images
module "kms_ecr" {
  source = "../../modules/kms"

  project     = var.project
  environment = var.environment
  purpose     = "ecr"
}

# ECR Module (for container images)
module "ecr" {
  source = "../../modules/ecr"

  project     = var.project
  environment = var.environment
  kms_key_arn = module.kms_ecr.key_arn
}

# KMS key for SNS alarm notifications and SSM CloudWatch Agent config
module "kms_monitoring" {
  source = "../../modules/kms"

  project            = var.project
  environment        = var.environment
  purpose            = "monitoring"
  service_principals = ["cloudwatch.amazonaws.com", "sns.amazonaws.com"]
}

# Monitoring Module (CloudWatch Agent config, log group, SNS topic, baseline alarms)
module "monitoring" {
  source = "../../modules/monitoring"

  project                 = var.project
  environment             = var.environment
  monitoring_kms_key_arn  = module.kms_monitoring.key_arn
  logs_kms_key_arn        = module.kms_logs.key_arn
  alb_arn_suffix          = module.alb.alb_arn_suffix
  target_group_arn_suffix = module.alb.target_group_arn_suffix
  # Compute the ASG name locally (same pattern as modules/iam) so monitoring creates
  # the CloudWatch Agent SSM parameter and log group before EC2 launches instances.
  asg_name                   = "${var.project}-${var.environment}-web-asg"
  rds_instance_identifier    = module.rds.primary_identifier
  redis_replication_group_id = module.elasticache.replication_group_id
  alarm_email                = var.alarm_email
}
