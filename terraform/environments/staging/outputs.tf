output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb.alb_dns_name
}

output "alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value       = module.alb.alb_zone_id
}

output "waf_web_acl_arn" {
  description = "ARN of the WAFv2 Web ACL protecting the ALB"
  value       = module.waf.web_acl_arn
}

output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = module.rds.db_endpoint
  sensitive   = true
}

output "rds_port" {
  description = "RDS instance port"
  value       = module.rds.db_port
}

output "redis_primary_endpoint" {
  description = "ElastiCache Redis primary endpoint address"
  value       = module.elasticache.primary_endpoint_address
}

output "redis_reader_endpoint" {
  description = "ElastiCache Redis reader endpoint address"
  value       = module.elasticache.reader_endpoint_address
}

output "redis_port" {
  description = "ElastiCache Redis port"
  value       = module.elasticache.port
}

output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = module.ecr.repository_url
}

output "s3_assets_bucket" {
  description = "S3 bucket for static assets"
  value       = module.s3.assets_bucket_name
}

output "s3_backup_bucket" {
  description = "S3 bucket for backups"
  value       = module.s3.backup_bucket_name
}

output "asg_name" {
  description = "Auto Scaling Group name"
  value       = module.ec2.asg_name
}

output "instance_profile_name" {
  description = "EC2 instance profile name"
  value       = module.iam.instance_profile_name
}

output "alarm_topic_arn" {
  description = "SNS topic ARN for CloudWatch alarms"
  value       = module.monitoring.alarm_topic_arn
}

output "cloudwatch_agent_config_parameter" {
  description = "SSM parameter storing the CloudWatch Agent configuration"
  value       = module.monitoring.cloudwatch_agent_config_parameter_name
}
