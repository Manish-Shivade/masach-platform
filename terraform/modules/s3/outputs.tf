output "assets_bucket_name" { value = aws_s3_bucket.assets.bucket }
output "assets_bucket_arn" { value = aws_s3_bucket.assets.arn }
output "backup_bucket_name" { value = aws_s3_bucket.backup.bucket }
output "backup_bucket_arn" { value = aws_s3_bucket.backup.arn }
output "tf_state_bucket" { value = one(aws_s3_bucket.tf_state[*].bucket) }
output "tf_lock_table" { value = one(aws_dynamodb_table.tf_locks[*].name) }
