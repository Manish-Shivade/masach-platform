variable "project" { type = string }
variable "environment" { type = string }

variable "kms_key_arn" {
  type        = string
  description = "KMS CMK ARN used to encrypt the ECR repository"
}
