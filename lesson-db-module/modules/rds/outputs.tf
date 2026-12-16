output "endpoint" {
  description = "Writer endpoint: the instance endpoint for RDS, or the cluster endpoint for Aurora."
  value       = local.is_aurora ? aws_rds_cluster.this[0].endpoint : aws_db_instance.this[0].endpoint
}

output "reader_endpoint" {
  description = "Aurora reader endpoint (load-balanced across read replicas). Null for a plain RDS instance."
  value       = local.is_aurora ? aws_rds_cluster.this[0].reader_endpoint : null
}

output "port" {
  description = "Port the database listens on."
  value       = local.port
}

output "db_name" {
  description = "Name of the default database."
  value       = var.db_name
}

output "security_group_id" {
  description = "Id of the security group attached to the database."
  value       = aws_security_group.this.id
}

output "subnet_group_name" {
  description = "Name of the DB subnet group used by the database."
  value       = aws_db_subnet_group.this.name
}

output "parameter_group_name" {
  description = "Name of the (cluster) parameter group used by the database."
  value       = local.is_aurora ? aws_rds_cluster_parameter_group.this[0].name : aws_db_parameter_group.this[0].name
}

output "cluster_id" {
  description = "Aurora cluster id. Null for a plain RDS instance."
  value       = local.is_aurora ? aws_rds_cluster.this[0].id : null
}

output "instance_id" {
  description = "RDS instance id. Null when use_aurora = true."
  value       = local.is_aurora ? null : aws_db_instance.this[0].id
}
