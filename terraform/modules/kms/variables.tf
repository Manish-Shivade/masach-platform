variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "purpose" {
  type        = string
  description = "What the key is for, e.g. s3, rds, logs. Used in the name and alias."
}

variable "service_principals" {
  type        = list(string)
  default     = []
  description = "AWS services that need to use the key directly, e.g. logs.us-east-1.amazonaws.com."
}

variable "allow_autoscaling_service_role" {
  type        = bool
  default     = false
  description = "Allow AWSServiceRoleForAutoScaling to use this CMK and create grants for encrypted EBS volumes."
}
