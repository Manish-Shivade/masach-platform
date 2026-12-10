variable "project" { type = string }
variable "environment" { type = string }

variable "ecr_repository_arn" {
  type        = string
  description = "ARN of the ECR repository that CI/CD can push images to"
}

variable "asg_name" {
  type        = string
  description = "Optional Auto Scaling Group name for instance refresh permissions"
  default     = ""
}
