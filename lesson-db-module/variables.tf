#
# General
#

variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

#
# Networking
#

variable "vpc_id" {
  description = "Id of the VPC the database is created in."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet ids (at least two, in different AZs) used for the DB subnet group."
  type        = list(string)
}

#
# Engine selection (RDS vs Aurora)
#

variable "use_aurora" {
  description = "true -> create an Aurora cluster; false -> create a plain RDS instance."
  type        = bool
  default     = false
}

variable "engine" {
  description = "Database engine: postgres, mysql, aurora-postgresql or aurora-mysql."
  type        = string
  default     = "postgres"
}

variable "engine_version" {
  description = "Engine version."
  type        = string
  default     = "15.4"
}

variable "parameter_group_family" {
  description = "Parameter group family matching engine and engine_version."
  type        = string
  default     = "postgres15"
}

#
# Compute / storage
#

variable "instance_class" {
  description = "Instance class for the RDS instance or Aurora cluster instances."
  type        = string
  default     = "db.t3.medium"
}

variable "multi_az" {
  description = "Enable Multi-AZ for a plain RDS instance. Ignored for Aurora."
  type        = bool
  default     = false
}

variable "aurora_instance_count" {
  description = "Number of instances in the Aurora cluster. Ignored when use_aurora = false."
  type        = number
  default     = 2
}

#
# Database credentials
#

variable "db_name" {
  description = "Name of the default database."
  type        = string
  default     = "appdb"
}

variable "master_username" {
  description = "Master username."
  type        = string
  default     = "dbadmin"
}

variable "master_password" {
  description = "Master password."
  type        = string
  sensitive   = true
}

#
# Access control
#

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to connect to the database."
  type        = list(string)
  default     = []
}

variable "allowed_security_group_ids" {
  description = "Security group ids (e.g. the application's SG) allowed to connect to the database."
  type        = list(string)
  default     = []
}
