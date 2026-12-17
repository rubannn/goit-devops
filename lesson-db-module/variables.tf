#
# General
#

variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

#
# VPC / EKS
#

variable "availability_zones" {
  description = "Three availability zones in the selected region."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "cluster_name" {
  description = "Name of the EKS cluster."
  type        = string
  default     = "devops-rnn-eks-lesson-db-module"
}

variable "kubernetes_version" {
  description = "Kubernetes version for the EKS control plane."
  type        = string
  default     = "1.30"
}

variable "node_instance_type" {
  description = "EC2 instance type for the EKS managed node group."
  type        = string
  default     = "t3.medium"
}

variable "node_desired_size" {
  description = "Desired number of worker nodes."
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Minimum number of worker nodes."
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum number of worker nodes."
  type        = number
  default     = 4
}

#
# Jenkins
#

variable "jenkins_namespace" {
  description = "Kubernetes namespace for Jenkins."
  type        = string
  default     = "jenkins"
}

variable "jenkins_chart_version" {
  description = "Version of the jenkinsci/jenkins Helm chart."
  type        = string
  default     = "5.1.0"
}

variable "jenkins_admin_user" {
  description = "Jenkins administrator username."
  type        = string
  default     = "admin"
}

variable "jenkins_admin_password" {
  description = "Jenkins administrator password. Provide via terraform.tfvars or TF_VAR_jenkins_admin_password, never commit it."
  type        = string
  sensitive   = true
}

variable "jenkins_service_type" {
  description = "Kubernetes Service type for the Jenkins controller UI."
  type        = string
  default     = "LoadBalancer"
}

#
# Argo CD
#

variable "argocd_namespace" {
  description = "Kubernetes namespace for Argo CD."
  type        = string
  default     = "argocd"
}

variable "argocd_chart_version" {
  description = "Version of the argo/argo-cd Helm chart."
  type        = string
  default     = "7.3.11"
}

variable "argocd_server_service_type" {
  description = "Kubernetes Service type for the Argo CD server UI."
  type        = string
  default     = "LoadBalancer"
}

variable "argocd_app_name" {
  description = "Name of the Argo CD Application that tracks the django-app Helm chart."
  type        = string
  default     = "django-app"
}

variable "django_app_namespace" {
  description = "Namespace the django-app chart is deployed to by Argo CD."
  type        = string
  default     = "default"
}

# --- Helm chart repository watched by Argo CD (updated by the Jenkins pipeline) ---

variable "helm_chart_repo_url" {
  description = "Git repository URL containing charts/django-app, e.g. https://github.com/<user>/goit-devops.git."
  type        = string
}

variable "helm_chart_repo_branch" {
  description = "Branch Argo CD tracks for the Helm chart (the branch Jenkins pushes the new image tag to)."
  type        = string
  default     = "main"
}

variable "helm_chart_path" {
  description = "Path to the Helm chart inside helm_chart_repo_url."
  type        = string
  default     = "lesson-db-module/charts/django-app"
}

variable "helm_chart_repo_username" {
  description = "Git username for a private helm_chart_repo_url. Leave empty for a public repository."
  type        = string
  default     = ""
}

variable "helm_chart_repo_token" {
  description = "Git password/token for a private helm_chart_repo_url. Leave empty for a public repository."
  type        = string
  default     = ""
  sensitive   = true
}

#
# RDS module: engine selection (RDS vs Aurora)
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
# RDS module: compute / storage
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
# RDS module: database credentials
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
# RDS module: access control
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
