output "db_endpoint" {
  value     = aws_db_instance.primary.endpoint
  sensitive = true
}
output "db_port" { value = aws_db_instance.primary.port }
output "db_name" { value = aws_db_instance.primary.db_name }
output "primary_identifier" { value = aws_db_instance.primary.identifier }
output "replica_endpoint" {
  value     = aws_db_instance.replica.endpoint
  sensitive = true
}
output "db_subnet_group_name" { value = aws_db_subnet_group.main.name }
