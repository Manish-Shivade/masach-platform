# One customer-managed key per purpose (s3, rds, logs...). Keeping them
# separate means a policy change or a key problem only touches one thing.

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "key" {
  #checkov:skip=CKV_AWS_109:In a key policy, resource "*" means this key only
  #checkov:skip=CKV_AWS_111:In a key policy, resource "*" means this key only
  #checkov:skip=CKV_AWS_356:In a key policy, resource "*" means this key only
  # Account root gets full control, so IAM policies can grant access to the key.
  statement {
    sid       = "AccountAdmin"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }

  # Only added when an AWS service needs to use the key itself
  # (CloudWatch Logs is the usual one).
  dynamic "statement" {
    for_each = length(var.service_principals) > 0 ? [1] : []

    content {
      sid = "AllowServices"
      actions = [
        "kms:Encrypt*",
        "kms:Decrypt*",
        "kms:ReEncrypt*",
        "kms:GenerateDataKey*",
        "kms:Describe*",
      ]
      resources = ["*"]

      principals {
        type        = "Service"
        identifiers = var.service_principals
      }
    }
  }

  # Required when an Auto Scaling group launches EC2 instances with EBS volumes
  # encrypted by a customer-managed key.
  dynamic "statement" {
    for_each = var.allow_autoscaling_service_role ? [1] : []

    content {
      sid = "AllowAutoScalingServiceRoleUse"
      actions = [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:ReEncrypt*",
        "kms:GenerateDataKey*",
        "kms:DescribeKey",
      ]
      resources = ["*"]

      principals {
        type        = "AWS"
        identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling"]
      }
    }
  }

  dynamic "statement" {
    for_each = var.allow_autoscaling_service_role ? [1] : []

    content {
      sid       = "AllowAutoScalingServiceRoleGrants"
      actions   = ["kms:CreateGrant"]
      resources = ["*"]

      principals {
        type        = "AWS"
        identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/autoscaling.amazonaws.com/AWSServiceRoleForAutoScaling"]
      }

      condition {
        test     = "Bool"
        variable = "kms:GrantIsForAWSResource"
        values   = ["true"]
      }
    }
  }
}

resource "aws_kms_key" "this" {
  description             = "${var.project}-${var.environment} ${var.purpose}"
  enable_key_rotation     = true
  deletion_window_in_days = 30
  policy                  = data.aws_iam_policy_document.key.json

  tags = {
    Name    = "${var.project}-${var.environment}-${var.purpose}"
    Purpose = var.purpose
  }
}

resource "aws_kms_alias" "this" {
  name          = "alias/${var.project}-${var.environment}-${var.purpose}"
  target_key_id = aws_kms_key.this.key_id
}
