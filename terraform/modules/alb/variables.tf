variable "project" { type = string }
variable "environment" { type = string }
variable "vpc_id" { type = string }
variable "public_subnet_ids" { type = list(string) }
variable "alb_sg_id" { type = string }
variable "certificate_arn" {
  type    = string
  default = ""
}
variable "waf_acl_arn" {
  description = "ARN of the WAFv2 Web ACL to associate with the ALB"
  type        = string
}
