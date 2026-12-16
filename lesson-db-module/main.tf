module "rds" {
  source = "./modules/rds"

  name_prefix = "devops-rnn-rds-lesson-db-module"

  use_aurora             = var.use_aurora
  engine                 = var.engine
  engine_version         = var.engine_version
  parameter_group_family = var.parameter_group_family
  instance_class         = var.instance_class
  multi_az               = var.multi_az
  aurora_instance_count  = var.aurora_instance_count

  db_name         = var.db_name
  master_username = var.master_username
  master_password = var.master_password

  vpc_id     = var.vpc_id
  subnet_ids = var.subnet_ids

  allowed_cidr_blocks        = var.allowed_cidr_blocks
  allowed_security_group_ids = var.allowed_security_group_ids

  tags = {
    Project = "lesson-db-module"
  }
}
