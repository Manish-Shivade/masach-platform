# ─────────────────────────────────────────────
# S3 Module — Assets + Backups + State
# ─────────────────────────────────────────────

# Static Assets Bucket
resource "aws_s3_bucket" "assets" {
  #checkov:skip=CKV2_AWS_62:Nothing consumes events from this bucket yet
  #checkov:skip=CKV_AWS_144:Assets can be rebuilt from source, replication not worth the cost
  bucket        = "${var.project}-${var.environment}-assets"
  force_destroy = false
  tags          = { Name = "${var.project}-${var.environment}-assets", Purpose = "static-assets" }
}

resource "aws_s3_bucket_versioning" "assets" {
  bucket = aws_s3_bucket.assets.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "assets" {
  bucket = aws_s3_bucket.assets.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    # Cuts KMS request costs a lot on busy buckets.
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_logging" "assets" {
  bucket        = aws_s3_bucket.assets.id
  target_bucket = aws_s3_bucket.access_logs.id
  target_prefix = "assets/"
}

resource "aws_s3_bucket_public_access_block" "assets" {
  bucket                  = aws_s3_bucket.assets.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "assets" {
  bucket = aws_s3_bucket.assets.id

  rule {
    id     = "assets-housekeeping"
    status = "Enabled"
    filter { prefix = "" }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    # Old versions pile up quietly. Keep 90 days of history, then drop them.
    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }
}

data "aws_iam_policy_document" "assets" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.assets.arn, "${aws_s3_bucket.assets.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "assets" {
  bucket = aws_s3_bucket.assets.id
  policy = data.aws_iam_policy_document.assets.json
}

# Access logs for the buckets above. S3 log delivery can't write to a
# KMS-encrypted bucket, so this one uses SSE-S3 on purpose.
resource "aws_s3_bucket" "access_logs" {
  #checkov:skip=CKV_AWS_18:This is the log destination, it can't log to itself
  #checkov:skip=CKV_AWS_145:S3 server access logs can't be delivered to a KMS bucket
  #checkov:skip=CKV_AWS_144:Logs aren't worth the cost of cross-region replication
  #checkov:skip=CKV2_AWS_62:No event consumers for log objects
  bucket        = "${var.project}-${var.environment}-access-logs"
  force_destroy = false
  tags          = { Name = "${var.project}-${var.environment}-access-logs", Purpose = "s3-access-logs" }
}

resource "aws_s3_bucket_versioning" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "access_logs" {
  bucket                  = aws_s3_bucket.access_logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id

  rule {
    id     = "expire-logs"
    status = "Enabled"
    filter { prefix = "" }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    expiration {
      days = 90
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

# Log delivery needs permission to write into the log bucket.
data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "access_logs" {
  statement {
    sid       = "S3LogDelivery"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.access_logs.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["logging.s3.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }

  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.access_logs.arn, "${aws_s3_bucket.access_logs.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id
  policy = data.aws_iam_policy_document.access_logs.json
}

# Backup Bucket (cross-region replication target)
resource "aws_s3_bucket" "backup" {
  #checkov:skip=CKV2_AWS_62:Nothing consumes events from this bucket yet
  #checkov:skip=CKV_AWS_144:Cross-region replication comes with the Backup & DR milestone
  bucket        = "${var.project}-${var.environment}-backups"
  force_destroy = false
  tags          = { Name = "${var.project}-${var.environment}-backups", Purpose = "backups" }
}

resource "aws_s3_bucket_versioning" "backup" {
  bucket = aws_s3_bucket.backup.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backup" {
  bucket = aws_s3_bucket.backup.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    # Cuts KMS request costs a lot on busy buckets.
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_logging" "backup" {
  bucket        = aws_s3_bucket.backup.id
  target_bucket = aws_s3_bucket.access_logs.id
  target_prefix = "backup/"
}

resource "aws_s3_bucket_public_access_block" "backup" {
  bucket                  = aws_s3_bucket.backup.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "backup" {
  bucket = aws_s3_bucket.backup.id

  rule {
    id     = "backup-lifecycle"
    status = "Enabled"
    filter { prefix = "" }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
    transition {
      days          = 90
      storage_class = "GLACIER"
    }
    expiration {
      days = 365
    }
  }
}

data "aws_iam_policy_document" "backup" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.backup.arn, "${aws_s3_bucket.backup.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "backup" {
  bucket = aws_s3_bucket.backup.id
  policy = data.aws_iam_policy_document.backup.json
}

# Terraform State Bucket (bootstrap — created once in the primary environment)
resource "aws_s3_bucket" "tf_state" {
  #checkov:skip=CKV2_AWS_62:Nothing consumes events from the state bucket
  #checkov:skip=CKV_AWS_144:Cross-region replication comes with the Backup & DR milestone
  count         = var.create_tf_backend ? 1 : 0
  bucket        = "${var.project}-terraform-state"
  force_destroy = false
  tags          = { Name = "${var.project}-terraform-state", Purpose = "terraform-state" }
}

resource "aws_s3_bucket_versioning" "tf_state" {
  count  = var.create_tf_backend ? 1 : 0
  bucket = aws_s3_bucket.tf_state[0].id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tf_state" {
  count  = var.create_tf_backend ? 1 : 0
  bucket = aws_s3_bucket.tf_state[0].id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    # Cuts KMS request costs on frequent state reads and writes.
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_logging" "tf_state" {
  count         = var.create_tf_backend ? 1 : 0
  bucket        = aws_s3_bucket.tf_state[0].id
  target_bucket = aws_s3_bucket.access_logs.id
  target_prefix = "tf-state/"
}

resource "aws_s3_bucket_public_access_block" "tf_state" {
  count                   = var.create_tf_backend ? 1 : 0
  bucket                  = aws_s3_bucket.tf_state[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "tf_state" {
  count  = var.create_tf_backend ? 1 : 0
  bucket = aws_s3_bucket.tf_state[0].id

  rule {
    id     = "tf-state-housekeeping"
    status = "Enabled"
    filter { prefix = "" }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    # Keep 90 days of prior state versions for rollback, then expire old snapshots.
    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }
}

data "aws_iam_policy_document" "tf_state" {
  count = var.create_tf_backend ? 1 : 0

  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.tf_state[0].arn, "${aws_s3_bucket.tf_state[0].arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "tf_state" {
  count  = var.create_tf_backend ? 1 : 0
  bucket = aws_s3_bucket.tf_state[0].id
  policy = data.aws_iam_policy_document.tf_state[0].json
}

# DynamoDB for Terraform state locking
resource "aws_dynamodb_table" "tf_locks" {
  count        = var.create_tf_backend ? 1 : 0
  name         = "${var.project}-terraform-locks"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  point_in_time_recovery {
    enabled = true
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = var.kms_key_arn
  }

  tags = { Name = "${var.project}-terraform-locks", Purpose = "terraform-state-lock" }
}
