variable "project" {
  description = "Project name used for resource naming and tagging"
  type        = string
}

variable "environment" {
  description = "Deployment environment (dev / staging / prod)"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for the ElastiCache subnet group"
  type        = list(string)
}

variable "cache_sg_id" {
  description = "Security group ID allowing Redis access from web servers"
  type        = string
}

variable "kms_key_arn" {
  description = "KMS CMK ARN used for ElastiCache encryption at rest"
  type        = string
}

variable "logs_kms_key_arn" {
  description = "KMS CMK ARN used for ElastiCache CloudWatch log groups"
  type        = string
}

variable "auth_token" {
  description = "AUTH token required when connecting to Redis over TLS"
  type        = string
  sensitive   = true
}

variable "node_type" {
  description = "ElastiCache node instance type"
  type        = string
  default     = "cache.t3.small"
}

variable "engine_version" {
  description = "Redis engine version"
  type        = string
  default     = "7.1"
}

variable "num_cache_clusters" {
  description = "Number of cache clusters (primary + replicas) in the replication group"
  type        = number
  default     = 2

  validation {
    condition     = var.num_cache_clusters >= 2
    error_message = "At least 2 cache clusters are required when Multi-AZ automatic failover is enabled."
  }
}

variable "snapshot_retention_limit" {
  description = "Number of days to retain automated ElastiCache snapshots"
  type        = number
  default     = 7
}
