variable "project" { type = string }
variable "environment" { type = string }

variable "kms_key_arn" {
  type        = string
  description = "CMK used to encrypt the S3 buckets and DynamoDB state-lock table."
}

variable "create_tf_backend" {
  type        = bool
  default     = true
  description = "Whether to provision the shared Terraform state S3 bucket and DynamoDB lock table. Disable in secondary environments to avoid resource name collisions."
}
