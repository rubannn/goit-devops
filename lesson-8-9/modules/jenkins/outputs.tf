output "namespace" {
  value = kubernetes_namespace.jenkins.metadata[0].name
}

output "release_name" {
  value = helm_release.jenkins.name
}

output "admin_user" {
  value = var.admin_user
}

output "admin_password" {
  value     = var.admin_password
  sensitive = true
}
