resource "aws_db_subnet_group" "this" {
  name        = "${var.name}-database"
  description = "Isolated database subnets for ${var.name}."
  subnet_ids  = var.subnet_ids

  tags = {
    Name = "${var.name}-database"
    Tier = "database"
  }
}

resource "aws_db_instance" "this" {
  #checkov:skip=CKV_AWS_118: Enhanced Monitoring adds CloudWatch costs; standard RDS metrics, alarms, and dashboard are configured.
  #checkov:skip=CKV_AWS_157: Development is intentionally single-AZ for cost; production defaults to Multi-AZ.
  #checkov:skip=CKV_AWS_353: Performance Insights retention and pricing are account-dependent; standard CloudWatch metrics are enabled.
  #checkov:skip=CKV2_AWS_30: General query logging can incur significant charges and expose SQL values; PostgreSQL and upgrade logs are exported.
  identifier                          = var.identifier
  engine                              = "postgres"
  engine_version                      = var.engine_version != "" ? var.engine_version : null
  instance_class                      = var.instance_class
  allocated_storage                   = var.allocated_storage
  max_allocated_storage               = var.max_allocated_storage
  storage_type                        = "gp3"
  storage_encrypted                   = true
  db_name                             = var.database_name
  username                            = var.master_username
  manage_master_user_password         = true
  iam_database_authentication_enabled = true
  port                                = 5432
  db_subnet_group_name                = aws_db_subnet_group.this.name
  vpc_security_group_ids              = [var.security_group_id]
  publicly_accessible                 = false
  multi_az                            = var.multi_az
  backup_retention_period             = var.backup_retention_days
  auto_minor_version_upgrade          = true
  deletion_protection                 = var.deletion_protection
  skip_final_snapshot                 = var.skip_final_snapshot
  final_snapshot_identifier           = var.skip_final_snapshot ? null : var.final_snapshot_identifier
  copy_tags_to_snapshot               = true
  enabled_cloudwatch_logs_exports = [
    "postgresql",
    "upgrade",
  ]

  tags = {
    Name = var.identifier
    Tier = "database"
  }
}
