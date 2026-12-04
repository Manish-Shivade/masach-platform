# ─────────────────────────────────────────────
# RDS Module — MySQL with Multi-AZ + Replica
# ─────────────────────────────────────────────

resource "aws_db_subnet_group" "main" {
  name       = "${var.project}-${var.environment}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = { Name = "${var.project}-${var.environment}-db-subnet-group" }
}

resource "aws_db_parameter_group" "main" {
  name   = "${var.project}-${var.environment}-db-params"
  family = "mysql8.0"

  parameter {
    name  = "slow_query_log"
    value = "1"
  }
  parameter {
    name  = "long_query_time"
    value = "2"
  }
  parameter {
    name  = "log_output"
    value = "FILE"
  }
  parameter {
    name  = "require_secure_transport"
    value = "1"
  }

  tags = { Name = "${var.project}-${var.environment}-db-params" }
}

# Primary RDS Instance
resource "aws_db_instance" "primary" {
  identifier     = "${var.project}-${var.environment}-mysql-primary"
  engine         = "mysql"
  engine_version = var.engine_version
  instance_class = var.instance_class

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.db_sg_id]
  parameter_group_name   = aws_db_parameter_group.main.name

  allocated_storage     = 100
  max_allocated_storage = 500
  storage_type          = "gp3"
  storage_encrypted     = true
  kms_key_id            = var.kms_key_arn

  multi_az                            = var.multi_az
  publicly_accessible                 = false
  deletion_protection                 = true
  copy_tags_to_snapshot               = true
  iam_database_authentication_enabled = true
  skip_final_snapshot                 = false
  final_snapshot_identifier           = "${var.project}-${var.environment}-mysql-final-snapshot"

  backup_retention_period = var.backup_retention
  backup_window           = "03:00-04:00"
  maintenance_window      = "sun:05:00-sun:06:00"

  enabled_cloudwatch_logs_exports = ["error", "general", "slowquery"]
  monitoring_interval             = 60
  monitoring_role_arn             = aws_iam_role.rds_monitoring.arn

  performance_insights_enabled          = true
  performance_insights_retention_period = 7
  performance_insights_kms_key_id       = var.kms_key_arn

  auto_minor_version_upgrade = true

  tags = { Name = "${var.project}-${var.environment}-mysql-primary" }
}

# Read Replica
resource "aws_db_instance" "replica" {
  #checkov:skip=CKV_AWS_133:Automated backups are managed on the Multi-AZ primary instance
  #checkov:skip=CKV_AWS_157:Read replica runs single-AZ; high availability is provided by the Multi-AZ primary
  identifier          = "${var.project}-${var.environment}-mysql-replica"
  replicate_source_db = aws_db_instance.primary.identifier
  instance_class      = var.instance_class

  vpc_security_group_ids = [var.db_sg_id]
  publicly_accessible    = false
  storage_encrypted      = true
  deletion_protection    = true
  copy_tags_to_snapshot  = true

  backup_retention_period = 0

  enabled_cloudwatch_logs_exports = ["error", "general", "slowquery"]
  monitoring_interval             = 60
  monitoring_role_arn             = aws_iam_role.rds_monitoring.arn

  performance_insights_enabled          = true
  performance_insights_retention_period = 7
  performance_insights_kms_key_id       = var.kms_key_arn

  auto_minor_version_upgrade = true

  tags = { Name = "${var.project}-${var.environment}-mysql-replica" }
}

# Enhanced Monitoring Role
resource "aws_iam_role" "rds_monitoring" {
  name = "${var.project}-${var.environment}-rds-monitoring"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "monitoring.rds.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  role       = aws_iam_role.rds_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}
