variable "project" { type = string }
variable "environment" { type = string }
variable "vpc_id" { type = string }
variable "private_subnet_ids" { type = list(string) }
variable "web_sg_id" { type = string }
variable "instance_profile_arn" { type = string }
variable "target_group_arn" { type = string }
variable "ebs_kms_key_arn" {
  type        = string
  description = "KMS CMK ARN used to encrypt EC2 root EBS volumes"
}
variable "ami_id" { type = string }
variable "instance_type" {
  type    = string
  default = "t3.medium"
}
variable "min_size" {
  type    = number
  default = 2
}
variable "max_size" {
  type    = number
  default = 6
}
variable "desired_capacity" {
  type    = number
  default = 2
}
