variable "project" { type = string }
variable "environment" { type = string }
variable "vpc_cidr" { type = string }
variable "azs" { type = list(string) }
variable "public_subnets" { type = list(string) }
variable "private_subnets" { type = list(string) }

variable "flow_logs_kms_key_arn" {
  type        = string
  default     = null
  description = "KMS key ARN used to encrypt the VPC flow logs CloudWatch log group."
}
