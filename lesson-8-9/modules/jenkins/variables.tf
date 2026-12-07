variable "cluster_name" {
  description = "Name of the EKS cluster Jenkins is installed into."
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
  description = "Kubernetes namespace for the Jenkins release."
  type        = string
  default     = "jenkins"
}

variable "chart_version" {
  description = "Version of the jenkinsci/jenkins Helm chart."
  type        = string
  default     = "5.1.0"
}

variable "admin_user" {
  description = "Jenkins administrator username."
  type        = string
  default     = "admin"
}

variable "admin_password" {
  description = "Jenkins administrator password."
  type        = string
  sensitive   = true
}

variable "service_type" {
  description = "Kubernetes Service type for the Jenkins controller UI."
  type        = string
  default     = "LoadBalancer"
}

variable "agent_namespace" {
  description = "Namespace used by Jenkins to spawn Kubernetes build agents (Kaniko + Git)."
  type        = string
  default     = "jenkins"
}
