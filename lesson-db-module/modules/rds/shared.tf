locals {
  is_mysql_family = contains(["mysql", "aurora-mysql"], var.engine)
  is_aurora       = var.use_aurora

  default_port = local.is_mysql_family ? 3306 : 5432
  port         = coalesce(var.port, local.default_port)

  base_parameters = local.is_mysql_family ? [
    { name = "max_connections", value = "200" },
    { name = "general_log", value = "1" },
    { name = "sort_buffer_size", value = "2097152" },
    ] : [
    { name = "max_connections", value = "200" },
    { name = "log_statement", value = "ddl" },
    { name = "work_mem", value = "4096" },
  ]

  parameters = concat(local.base_parameters, var.parameters)
}

resource "aws_db_subnet_group" "this" {
  name       = "${var.name_prefix}-subnet-group"
  subnet_ids = var.subnet_ids

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-subnet-group"
  })
}

resource "aws_security_group" "this" {
  name        = "${var.name_prefix}-sg"
  description = "Access to the ${var.name_prefix} database"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-sg"
  })
}

resource "aws_security_group_rule" "ingress_cidr" {
  count = length(var.allowed_cidr_blocks) > 0 ? 1 : 0

  type              = "ingress"
  from_port         = local.port
  to_port           = local.port
  protocol          = "tcp"
  cidr_blocks       = var.allowed_cidr_blocks
  security_group_id = aws_security_group.this.id
}

resource "aws_security_group_rule" "ingress_security_groups" {
  count = length(var.allowed_security_group_ids)

  type                     = "ingress"
  from_port                = local.port
  to_port                  = local.port
  protocol                 = "tcp"
  source_security_group_id = var.allowed_security_group_ids[count.index]
  security_group_id        = aws_security_group.this.id
}

resource "aws_security_group_rule" "egress_all" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.this.id
}

resource "aws_db_parameter_group" "this" {
  count = local.is_aurora ? 0 : 1

  name   = "${var.name_prefix}-param-group"
  family = var.parameter_group_family

  dynamic "parameter" {
    for_each = local.parameters
    content {
      name  = parameter.value.name
      value = parameter.value.value
    }
  }

  tags = var.tags
}

resource "aws_rds_cluster_parameter_group" "this" {
  count = local.is_aurora ? 1 : 0

  name   = "${var.name_prefix}-cluster-param-group"
  family = var.parameter_group_family

  dynamic "parameter" {
    for_each = local.parameters
    content {
      name  = parameter.value.name
      value = parameter.value.value
    }
  }

  tags = var.tags
}
