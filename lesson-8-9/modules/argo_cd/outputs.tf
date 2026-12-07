output "namespace" {
  value = kubernetes_namespace.argocd.metadata[0].name
}

output "application_name" {
  value = var.app_name
}

output "initial_admin_password_command" {
  description = "Command to read the Argo CD initial admin password (default user: admin)."
  value       = "kubectl -n ${kubernetes_namespace.argocd.metadata[0].name} get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}
