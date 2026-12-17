locals {
  snapshot_identifier         = try(var.database.snapshot_identifier, null)
  restore_from_snapshot       = local.snapshot_identifier != null
  manage_master_user_password = var.database.enabled && try(var.database.manage_master_user_password, false)
  create_credentials_secret   = var.database.enabled && try(var.database.create_credentials_secret, true) && !local.restore_from_snapshot && !local.manage_master_user_password
  subnet_group_name           = try(var.database.subnet_type, "private") == "private" ? "${var.name_prefix}-db-subnets" : "${var.name_prefix}-db-${var.database.subnet_type}-subnets"
}

resource "aws_security_group" "database" {
  count = var.database.enabled ? 1 : 0

  name        = "${var.name_prefix}-db-sg"
  description = "Allow ECS services to reach RDS"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Database from ECS services"
    from_port       = var.database.port
    to_port         = var.database.port
    protocol        = "tcp"
    security_groups = [var.service_security_group_id]
  }

  dynamic "ingress" {
    for_each = toset(try(var.database.allowed_cidr_blocks, []))

    content {
      description = "Database from ${ingress.value}"
      from_port   = var.database.port
      to_port     = var.database.port
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-db-sg"
  })
}

resource "aws_db_subnet_group" "this" {
  count = var.database.enabled ? 1 : 0

  name       = local.subnet_group_name
  subnet_ids = var.subnet_ids

  tags = merge(var.tags, {
    Name = local.subnet_group_name
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "random_password" "database" {
  count = local.create_credentials_secret ? 1 : 0

  length  = 32
  special = true
}

resource "aws_secretsmanager_secret" "database" {
  count = local.create_credentials_secret ? 1 : 0

  name        = "${var.name_prefix}/database/credentials"
  description = "Database credentials for ${var.name_prefix}"

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-database-credentials"
  })
}

resource "aws_db_instance" "this" {
  count = var.database.enabled ? 1 : 0

  identifier                    = "${var.name_prefix}-db"
  snapshot_identifier           = local.snapshot_identifier
  engine                        = local.restore_from_snapshot ? null : var.database.engine
  engine_version                = local.restore_from_snapshot ? null : var.database.engine_version
  instance_class                = var.database.instance_class
  allocated_storage             = local.restore_from_snapshot ? null : var.database.allocated_storage
  max_allocated_storage         = var.database.max_allocated_storage
  storage_type                  = var.database.storage_type
  db_name                       = local.restore_from_snapshot ? null : var.database.db_name
  username                      = local.restore_from_snapshot ? null : var.database.username
  password                      = local.create_credentials_secret ? random_password.database[0].result : null
  manage_master_user_password   = local.manage_master_user_password
  master_user_secret_kms_key_id = try(var.database.master_user_secret_kms_key_id, null)
  port                          = var.database.port
  multi_az                      = var.database.multi_az
  publicly_accessible           = var.database.publicly_accessible
  storage_encrypted             = var.database.storage_encrypted
  db_subnet_group_name          = aws_db_subnet_group.this[0].name
  vpc_security_group_ids        = [aws_security_group.database[0].id]
  apply_immediately             = var.database.apply_immediately
  deletion_protection           = var.database.deletion_protection
  skip_final_snapshot           = var.database.skip_final_snapshot
  final_snapshot_identifier     = var.database.skip_final_snapshot ? null : coalesce(try(var.database.final_snapshot_identifier, null), "${var.name_prefix}-db-final")
  backup_retention_period       = var.database.backup_retention_period

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-db"
  })
}

resource "aws_secretsmanager_secret_version" "database" {
  count = local.create_credentials_secret ? 1 : 0

  secret_id = aws_secretsmanager_secret.database[0].id
  secret_string = jsonencode({
    username = var.database.username
    password = random_password.database[0].result
    engine   = var.database.engine
    host     = aws_db_instance.this[0].address
    port     = aws_db_instance.this[0].port
    dbname   = var.database.db_name
  })
}
