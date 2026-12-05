variable "project" { type = string }
variable "environment" { type = string }

variable "kms_key_arn" {
  type        = string
  description = "CMK used to encrypt the S3 buckets and DynamoDB state-lock table."
}
