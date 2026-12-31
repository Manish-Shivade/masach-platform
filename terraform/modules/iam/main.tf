# ─────────────────────────────────────────────
# IAM Module
# ─────────────────────────────────────────────

# EC2 Instance Role
resource "aws_iam_role" "ec2_instance_role" {
  name = "${var.project}-${var.environment}-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

# Attach AWS managed policies
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ec2_instance_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "cloudwatch" {
  role       = aws_iam_role.ec2_instance_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_iam_role_policy_attachment" "ecr_read" {
  role       = aws_iam_role.ec2_instance_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

# Custom policy for S3 access (assets bucket)
resource "aws_iam_policy" "s3_assets" {
  name        = "${var.project}-${var.environment}-s3-assets-policy"
  description = "Allow EC2 to read/write S3 assets bucket"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject", "s3:ListBucket"]
        Resource = [
          "arn:aws:s3:::${var.project}-${var.environment}-assets",
          "arn:aws:s3:::${var.project}-${var.environment}-assets/*"
        ]
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = "arn:aws:secretsmanager:*:*:secret:${var.project}/${var.environment}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"]
        Resource = "arn:aws:ssm:*:*:parameter/${var.project}/${var.environment}/*"
      },
      {
        # Scoped via kms:ViaService so EC2 can only use the assets CMK through S3.
        # Omit kms:EncryptionContext:aws:s3:arn because bucket_key_enabled sends the bucket ARN instead of object ARNs.
        Sid    = "S3AssetsKMS"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = var.s3_kms_key_arn
        Condition = {
          StringEquals = {
            "kms:ViaService" = "s3.${data.aws_region.current.name}.amazonaws.com"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "s3_assets" {
  role       = aws_iam_role.ec2_instance_role.name
  policy_arn = aws_iam_policy.s3_assets.arn
}

# Allow EC2 to decrypt container image layers from the CMK-encrypted ECR repository.
# AmazonEC2ContainerRegistryReadOnly does not include customer-managed KMS permissions.
resource "aws_iam_policy" "ecr_kms_pull" {
  name        = "${var.project}-${var.environment}-ecr-kms-pull-policy"
  description = "Allow EC2 to decrypt images from the CMK-encrypted ECR repository"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ECRPullKMS"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = var.ecr_kms_key_arn
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ecr.${data.aws_region.current.name}.amazonaws.com"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ecr_kms_pull" {
  role       = aws_iam_role.ec2_instance_role.name
  policy_arn = aws_iam_policy.ecr_kms_pull.arn
}

# Allow EC2 to decrypt the CloudWatch Agent config stored as an SSM SecureString.
resource "aws_iam_policy" "ssm_kms_decrypt" {
  name        = "${var.project}-${var.environment}-ssm-kms-decrypt-policy"
  description = "Allow EC2 to decrypt SSM SecureString parameters encrypted with the monitoring CMK"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "SSMMonitoringKMS"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = var.monitoring_kms_key_arn
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ssm.${data.aws_region.current.name}.amazonaws.com"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_kms_decrypt" {
  role       = aws_iam_role.ec2_instance_role.name
  policy_arn = aws_iam_policy.ssm_kms_decrypt.arn
}

# Instance Profile
# Ensure all EC2 role policies are attached before the instance profile ARN is
# exposed to module.ec2; otherwise greenfield instances can run user_data
# before ssm:GetParameter, CloudWatch, or monitoring KMS decrypt access exists.
resource "aws_iam_instance_profile" "web" {
  name = "${var.project}-${var.environment}-ec2-profile"
  role = aws_iam_role.ec2_instance_role.name

  depends_on = [
    aws_iam_role_policy_attachment.ssm,
    aws_iam_role_policy_attachment.cloudwatch,
    aws_iam_role_policy_attachment.ecr_read,
    aws_iam_role_policy_attachment.s3_assets,
    aws_iam_role_policy_attachment.ecr_kms_pull,
    aws_iam_role_policy_attachment.ssm_kms_decrypt,
  ]
}

# CI/CD Deploy Role (used by GitHub Actions)
resource "aws_iam_role" "deploy_role" {
  name = "${var.project}-${var.environment}-deploy-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
      Condition = {
        StringEquals = {
          "sts:ExternalId" = "${var.project}-github-actions"
        }
      }
    }]
  })
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  asg_name = var.asg_name != "" ? var.asg_name : "${var.project}-${var.environment}-web-asg"
}

resource "aws_iam_policy" "deploy_policy" {
  name        = "${var.project}-${var.environment}-deploy-policy"
  description = "Allow GitHub Actions to push images to ECR and trigger ASG instance refreshes"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # ecr:GetAuthorizationToken is a registry-level action that does not support resource ARNs.
        Sid      = "ECRAuthToken"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Sid    = "ECRRepositoryPush"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload"
        ]
        Resource = var.ecr_repository_arn
      },
      {
        # Pushing layers to a CMK-encrypted ECR repository requires KMS access via ECR.
        Sid    = "ECRRepositoryKMS"
        Effect = "Allow"
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey"
        ]
        Resource = var.ecr_kms_key_arn
        Condition = {
          StringEquals = {
            "kms:ViaService" = "ecr.${data.aws_region.current.name}.amazonaws.com"
          }
        }
      },
      {
        # DescribeInstanceRefreshes is a read-only action without resource-level scoping in AWS IAM.
        Sid      = "ASGDescribeRefresh"
        Effect   = "Allow"
        Action   = ["autoscaling:DescribeInstanceRefreshes"]
        Resource = "*"
      },
      {
        Sid      = "ASGStartRefresh"
        Effect   = "Allow"
        Action   = ["autoscaling:StartInstanceRefresh"]
        Resource = "arn:aws:autoscaling:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:autoScalingGroup:*:autoScalingGroupName/${local.asg_name}"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "deploy" {
  role       = aws_iam_role.deploy_role.name
  policy_arn = aws_iam_policy.deploy_policy.arn
}
