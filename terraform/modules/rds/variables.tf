variable "project" { type = string }
variable "environment" { type = string }
variable "vpc_id" { type = string }
variable "private_subnet_ids" { type = list(string) }
variable "db_sg_id" { type = string }
variable "db_name" { type = string }
variable "db_username" {
  type      = string
  sensitive = true
}
variable "db_password" {
  type      = string
  sensitive = true
}
variable "instance_class" {
  type    = string
  default = "db.t3.medium"
}
variable "engine_version" {
  type    = string
  default = "8.0"
}
variable "multi_az" {
  type    = bool
  default = true
}
variable "backup_retention" {
  type    = number
  default = 7
}
variable "kms_key_arn" {
  type        = string
  description = "KMS CMK ARN used to encrypt RDS storage and Performance Insights"
}
