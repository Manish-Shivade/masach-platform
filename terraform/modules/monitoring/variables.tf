variable "project" {
  description = "Project name used for resource naming and tagging"
  type        = string
}

variable "environment" {
  description = "Deployment environment (dev / staging / prod)"
  type        = string
}

variable "monitoring_kms_key_arn" {
  description = "KMS CMK ARN used to encrypt the alarms SNS topic and CloudWatch Agent SSM parameter"
  type        = string
}

variable "logs_kms_key_arn" {
  description = "KMS CMK ARN used to encrypt the EC2 CloudWatch log group"
  type        = string
}

variable "alb_arn_suffix" {
  description = "ALB ARN suffix for CloudWatch metrics (app/<name>/<id>)"
  type        = string
}

variable "target_group_arn_suffix" {
  description = "ALB target group ARN suffix for CloudWatch metrics (targetgroup/<name>/<id>)"
  type        = string
}

variable "asg_name" {
  description = "Auto Scaling Group name"
  type        = string
}

variable "rds_instance_identifier" {
  description = "Primary RDS DB instance identifier"
  type        = string
}

variable "redis_replication_group_id" {
  description = "ElastiCache Redis replication group ID"
  type        = string
}

variable "alarm_email" {
  description = "Optional email address to subscribe to the alarms SNS topic"
  type        = string
  default     = ""
}

variable "log_retention_days" {
  description = "CloudWatch log retention period in days for EC2 logs"
  type        = number
  default     = 365
}

variable "alb_5xx_threshold" {
  description = "Threshold for ALB-generated 5XX error count per minute"
  type        = number
  default     = 10
}

variable "asg_cpu_threshold" {
  description = "Threshold percentage for ASG average CPU utilization alarm"
  type        = number
  default     = 70
}

variable "rds_cpu_threshold" {
  description = "Threshold percentage for RDS primary CPU utilization alarm"
  type        = number
  default     = 80
}

variable "rds_free_storage_threshold_bytes" {
  description = "Minimum free storage threshold in bytes for RDS primary (default 10 GiB)"
  type        = number
  default     = 10737418240
}

variable "redis_memory_threshold" {
  description = "Threshold percentage for ElastiCache Redis memory usage alarm"
  type        = number
  default     = 80
}
