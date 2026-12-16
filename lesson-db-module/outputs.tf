output "db_endpoint" {
  description = "Writer endpoint of the database."
  value       = module.rds.endpoint
}

output "db_reader_endpoint" {
  description = "Aurora reader endpoint (null for a plain RDS instance)."
  value       = module.rds.reader_endpoint
}

output "db_port" {
  description = "Port the database listens on."
  value       = module.rds.port
}

output "db_security_group_id" {
  description = "Id of the security group attached to the database."
  value       = module.rds.security_group_id
}
