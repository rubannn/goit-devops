#
# General
#

variable "name_prefix" {
  description = "Prefix used to name every resource created by the module (subnet group, security group, parameter group, instance/cluster)."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource created by the module."
  type        = map(string)
  default     = {}
}

#
# Engine selection (RDS vs Aurora)
#

variable "use_aurora" {
  description = "true -> create an Aurora cluster (writer + optional readers); false -> create a single aws_db_instance."
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database engine. For use_aurora = false use \"postgres\" or \"mysql\". For use_aurora = true use \"aurora-postgresql\" or \"aurora-mysql\"."
  type        = string

  validation {
    condition     = contains(["postgres", "mysql", "aurora-postgresql", "aurora-mysql"], var.engine)
    error_message = "engine must be one of: postgres, mysql, aurora-postgresql, aurora-mysql."
  }
}

variable "engine_version" {
  description = "Engine version, e.g. \"15.4\" for postgres or \"8.0.mysql_aurora.3.05.2\" for aurora-mysql."
  type        = string
}

variable "parameter_group_family" {
  description = "DB/cluster parameter group family matching engine and engine_version, e.g. \"postgres15\", \"mysql8.0\", \"aurora-postgresql15\", \"aurora-mysql8.0\"."
  type        = string
}

variable "parameters" {
  description = "Extra/override parameters merged into the parameter group, in addition to the module's base set (max_connections, log_statement, work_mem or their MySQL equivalents)."
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

#
# Compute / storage
#

variable "instance_class" {
  description = "Instance class for the RDS instance, or for every Aurora cluster instance (e.g. db.t3.medium, db.r6g.large)."
  type        = string
  default     = "db.t3.medium"
}

variable "multi_az" {
  description = "For use_aurora = false: place the standby replica in a second AZ. Ignored for Aurora (Aurora is multi-AZ by storage design)."
  type        = bool
  default     = false
}

variable "aurora_instance_count" {
  description = "Number of instances in the Aurora cluster (1 writer + N-1 readers). Ignored when use_aurora = false."
  type        = number
  default     = 1

  validation {
    condition     = var.aurora_instance_count >= 1
    error_message = "aurora_instance_count must be at least 1."
  }
}

variable "allocated_storage" {
  description = "Allocated storage in GiB for a non-Aurora instance. Ignored for Aurora, which scales storage automatically."
  type        = number
  default     = 20
}

variable "storage_type" {
  description = "Storage type for a non-Aurora instance (gp3, gp2, io1). Ignored for Aurora."
  type        = string
  default     = "gp3"
}

#
# Database credentials
#

variable "db_name" {
  description = "Name of the default database created on the instance/cluster."
  type        = string
}

variable "master_username" {
  description = "Master username."
  type        = string
  default     = "dbadmin"
}

variable "master_password" {
  description = "Master password. Must be at least 8 characters."
  type        = string
  sensitive   = true
}

variable "port" {
  description = "Port the database listens on. Defaults are picked from the engine family when left null."
  type        = number
  default     = null
}

#
# Networking
#

variable "vpc_id" {
  description = "VPC id the security group is created in."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet ids (at least two, in different AZs) used for the DB subnet group."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "Provide at least two subnets in different availability zones."
  }
}

#
# Access control
#

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to connect to the database on var.port."
  type        = list(string)
  default     = []
}

variable "allowed_security_group_ids" {
  description = "Security group ids allowed to connect to the database on var.port (e.g. the application's SG)."
  type        = list(string)
  default     = []
}

#
# Backup / protection
#

variable "backup_retention_period" {
  description = "Number of days automated backups are retained."
  type        = number
  default     = 7
}

variable "skip_final_snapshot" {
  description = "Skip taking a final snapshot when the instance/cluster is destroyed. Set to false for production."
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Enable deletion protection on the instance/cluster."
  type        = bool
  default     = false
}
