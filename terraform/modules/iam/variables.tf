variable "project" { type = string }
variable "environment" { type = string }

variable "ecr_repository_arn" {
  type        = string
  description = "ARN of the ECR repository that CI/CD can push images to"
}

variable "s3_kms_key_arn" {
  type        = string
  description = "ARN of the KMS CMK encrypting the S3 assets bucket"
}

variable "ecr_kms_key_arn" {
  type        = string
  description = "ARN of the KMS CMK encrypting the ECR repository"
}

variable "monitoring_kms_key_arn" {
  type        = string
  description = "ARN of the KMS CMK encrypting the CloudWatch Agent SSM parameter"
}

variable "asg_name" {
  type        = string
  description = "Optional Auto Scaling Group name for instance refresh permissions"
  default     = ""
}
