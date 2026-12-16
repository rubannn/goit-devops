variable "cluster_name" {
  description = "Name of the EKS cluster Argo CD is installed into."
  type        = string
}

variable "cluster_endpoint" {
  description = "EKS cluster API endpoint."
  type        = string
}

variable "cluster_ca_certificate" {
  description = "Base64-encoded EKS cluster CA certificate."
  type        = string
  sensitive   = true
}

variable "namespace" {
  description = "Kubernetes namespace for the Argo CD release."
  type        = string
  default     = "argocd"
}

variable "chart_version" {
  description = "Version of the argo/argo-cd Helm chart."
  type        = string
  default     = "7.3.11"
}

variable "server_service_type" {
  description = "Kubernetes Service type for the Argo CD server UI."
  type        = string
  default     = "LoadBalancer"
}

variable "app_name" {
  description = "Name of the Argo CD Application that tracks the django-app Helm chart."
  type        = string
  default     = "django-app"
}

variable "app_repo_url" {
  description = "Git repository URL that holds the django-app Helm chart (values.yaml updated by the Jenkins pipeline)."
  type        = string
}

variable "app_repo_revision" {
  description = "Git branch/revision Argo CD tracks for the Helm chart."
  type        = string
  default     = "main"
}

variable "app_chart_path" {
  description = "Path to the Helm chart inside app_repo_url."
  type        = string
  default     = "charts/django-app"
}

variable "app_destination_namespace" {
  description = "Namespace the django-app chart is deployed to."
  type        = string
  default     = "default"
}

variable "app_repo_credentials_username" {
  description = "Git username for a private app_repo_url. Leave empty for a public repository."
  type        = string
  default     = ""
}

variable "app_repo_credentials_password" {
  description = "Git password/token for a private app_repo_url. Leave empty for a public repository."
  type        = string
  default     = ""
  sensitive   = true
}
