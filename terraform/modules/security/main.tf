# ─────────────────────────────────────────────
# Security Groups Module
# ─────────────────────────────────────────────

# ALB Security Group — public HTTPS/HTTP
resource "aws_security_group" "alb" {
  #checkov:skip=CKV2_AWS_5:Attached to aws_lb.main in modules/alb via alb_sg_id
  name        = "${var.project}-${var.environment}-alb-sg"
  description = "Security group for Application Load Balancer"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.project}-${var.environment}-alb-sg" }

  lifecycle { create_before_destroy = true }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  #checkov:skip=CKV_AWS_260:Public ALB accepts HTTP on port 80 solely to redirect to HTTPS 443
  security_group_id = aws_security_group.alb.id
  description       = "HTTP from internet (redirects to HTTPS)"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS from internet"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_web_http" {
  security_group_id            = aws_security_group.alb.id
  description                  = "HTTP traffic to web server target group"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.web.id
}

resource "aws_vpc_security_group_egress_rule" "alb_to_web_https" {
  security_group_id            = aws_security_group.alb.id
  description                  = "HTTPS traffic to web server target group"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.web.id
}

# Web Server Security Group — traffic from ALB only
resource "aws_security_group" "web" {
  #checkov:skip=CKV2_AWS_5:Attached to aws_launch_template.web in modules/ec2 via web_sg_id
  name        = "${var.project}-${var.environment}-web-sg"
  description = "Security group for web servers (ALB -> EC2)"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.project}-${var.environment}-web-sg" }

  lifecycle { create_before_destroy = true }
}

resource "aws_vpc_security_group_ingress_rule" "web_http_from_alb" {
  #checkov:skip=CKV_AWS_260:Ingress on port 80 is restricted to the ALB security group, not 0.0.0.0/0
  security_group_id            = aws_security_group.web.id
  description                  = "HTTP from ALB"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.alb.id
}

resource "aws_vpc_security_group_ingress_rule" "web_https_from_alb" {
  security_group_id            = aws_security_group.web.id
  description                  = "HTTPS from ALB"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.alb.id
}

resource "aws_vpc_security_group_ingress_rule" "web_ssh_from_vpc" {
  security_group_id = aws_security_group.web.id
  description       = "SSH from VPC (bastion only)"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.vpc_cidr
}

resource "aws_vpc_security_group_egress_rule" "web_to_db" {
  security_group_id            = aws_security_group.web.id
  description                  = "MySQL traffic to RDS database"
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
  referenced_security_group_id = aws_security_group.db.id
}

resource "aws_vpc_security_group_egress_rule" "web_to_cache" {
  security_group_id            = aws_security_group.web.id
  description                  = "Redis traffic to ElastiCache"
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
  referenced_security_group_id = aws_security_group.cache.id
}

resource "aws_vpc_security_group_egress_rule" "web_https_outbound" {
  security_group_id = aws_security_group.web.id
  description       = "Outbound HTTPS for AWS APIs (SSM, CloudWatch, ECR, S3) and package updates"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

# Database Security Group — traffic from web servers only (stateful, no egress needed)
resource "aws_security_group" "db" {
  #checkov:skip=CKV2_AWS_5:Attached to aws_db_instance.main in modules/rds via db_sg_id
  name        = "${var.project}-${var.environment}-db-sg"
  description = "Security group for RDS database (Web -> DB)"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.project}-${var.environment}-db-sg" }

  lifecycle { create_before_destroy = true }
}

resource "aws_vpc_security_group_ingress_rule" "db_mysql_from_web" {
  security_group_id            = aws_security_group.db.id
  description                  = "MySQL from web servers"
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
  referenced_security_group_id = aws_security_group.web.id
}

# ElastiCache Security Group — traffic from web servers only (stateful, no egress needed)
resource "aws_security_group" "cache" {
  #checkov:skip=CKV2_AWS_5:Attached to aws_elasticache_replication_group.main in modules/elasticache via cache_sg_id
  name        = "${var.project}-${var.environment}-cache-sg"
  description = "Security group for ElastiCache Redis"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.project}-${var.environment}-cache-sg" }

  lifecycle { create_before_destroy = true }
}

resource "aws_vpc_security_group_ingress_rule" "cache_redis_from_web" {
  security_group_id            = aws_security_group.cache.id
  description                  = "Redis from web servers"
  ip_protocol                  = "tcp"
  from_port                    = 6379
  to_port                      = 6379
  referenced_security_group_id = aws_security_group.web.id
}
