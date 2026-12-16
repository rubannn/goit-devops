variable "aws_region" {
  description = "AWS region for the workload."
  type        = string
  default     = "us-east-1"
}

variable "availability_zones" {
  description = "Three availability zones in the selected region."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "cluster_name" {
  description = "Name of the EKS cluster."
  type        = string
  default     = "devops-rnn-eks-lesson8-9"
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

# --- Jenkins ---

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

# --- Argo CD ---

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
  default     = "lesson-8-9/charts/django-app"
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
