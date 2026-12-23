output "alarm_topic_arn" {
  description = "ARN of the SNS topic receiving CloudWatch alarms"
  value       = aws_sns_topic.alarms.arn
}

output "cloudwatch_agent_config_parameter_name" {
  description = "SSM parameter name storing the CloudWatch Agent configuration"
  value       = aws_ssm_parameter.cloudwatch_agent_config.name
}

output "ec2_log_group_name" {
  description = "CloudWatch log group name for EC2 system and cloud-init logs"
  value       = aws_cloudwatch_log_group.ec2_system.name
}
