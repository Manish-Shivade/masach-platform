# ─────────────────────────────────────────────
# ElastiCache Module — Multi-AZ Redis Cluster
# ─────────────────────────────────────────────

resource "aws_elasticache_subnet_group" "main" {
  name        = "${var.project}-${var.environment}-cache-subnets"
  description = "Private subnets for ElastiCache Redis"
  subnet_ids  = var.private_subnet_ids

  tags = {
    Name = "${var.project}-${var.environment}-cache-subnets"
  }
}

resource "aws_elasticache_parameter_group" "main" {
  name        = "${var.project}-${var.environment}-redis7"
  family      = "redis7"
  description = "Redis 7 parameter group for ${var.project} ${var.environment}"

  parameter {
    name  = "maxmemory-policy"
    value = "allkeys-lru"
  }

  tags = {
    Name = "${var.project}-${var.environment}-redis7"
  }
}

resource "aws_cloudwatch_log_group" "slow_log" {
  name              = "/aws/elasticache/${var.project}-${var.environment}-redis/slow-log"
  retention_in_days = 365
  kms_key_id        = var.logs_kms_key_arn

  tags = {
    Name = "${var.project}-${var.environment}-redis-slow-log"
  }
}

resource "aws_cloudwatch_log_group" "engine_log" {
  name              = "/aws/elasticache/${var.project}-${var.environment}-redis/engine-log"
  retention_in_days = 365
  kms_key_id        = var.logs_kms_key_arn

  tags = {
    Name = "${var.project}-${var.environment}-redis-engine-log"
  }
}

resource "aws_elasticache_replication_group" "main" {
  replication_group_id = "${var.project}-${var.environment}-redis"
  description          = "Redis replication group for ${var.project} ${var.environment}"

  engine                     = "redis"
  engine_version             = var.engine_version
  node_type                  = var.node_type
  num_cache_clusters         = var.num_cache_clusters
  port                       = 6379
  parameter_group_name       = aws_elasticache_parameter_group.main.name
  subnet_group_name          = aws_elasticache_subnet_group.main.name
  security_group_ids         = [var.cache_sg_id]
  automatic_failover_enabled = true
  multi_az_enabled           = true

  at_rest_encryption_enabled = true
  kms_key_id                 = var.kms_key_arn
  transit_encryption_enabled = true
  transit_encryption_mode    = "required"
  auth_token                 = var.auth_token

  snapshot_retention_limit   = var.snapshot_retention_limit
  snapshot_window            = "04:00-05:00"
  maintenance_window         = "sun:06:00-sun:07:00"
  auto_minor_version_upgrade = true

  log_delivery_configuration {
    destination      = aws_cloudwatch_log_group.slow_log.name
    destination_type = "cloudwatch-logs"
    log_format       = "json"
    log_type         = "slow-log"
  }

  log_delivery_configuration {
    destination      = aws_cloudwatch_log_group.engine_log.name
    destination_type = "cloudwatch-logs"
    log_format       = "json"
    log_type         = "engine-log"
  }

  tags = {
    Name = "${var.project}-${var.environment}-redis"
  }
}
