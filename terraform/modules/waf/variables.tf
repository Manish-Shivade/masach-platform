variable "project" {
  description = "Project name used for resource naming and tagging"
  type        = string
}

variable "environment" {
  description = "Deployment environment (dev / staging / prod)"
  type        = string
}

variable "kms_key_arn" {
  description = "KMS key ARN for encrypting the WAF CloudWatch log group"
  type        = string
}

variable "rate_limit" {
  description = "Maximum requests per 5-minute window from a single IP before blocking"
  type        = number
  default     = 2000
}
