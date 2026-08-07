output "instance_profile_arn"  { value = aws_iam_instance_profile.web.arn }
output "instance_profile_name" { value = aws_iam_instance_profile.web.name }
output "ec2_role_arn"          { value = aws_iam_role.ec2_instance_role.arn }
output "deploy_role_arn"       { value = aws_iam_role.deploy_role.arn }
