resource "kubernetes_namespace" "argocd" {
  metadata {
    name = var.namespace
  }
}

resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.chart_version
  namespace  = kubernetes_namespace.argocd.metadata[0].name

  values = [
    templatefile("${path.module}/values.yaml", {
      server_service_type = var.server_service_type
    })
  ]
}

# App-of-apps: окремий Helm-чарт у charts/, що створює Argo CD Application
# (і, за потреби, Repository secret) для django-app chart.
resource "helm_release" "argocd_apps" {
  name      = "argocd-apps"
  chart     = "${path.module}/charts"
  namespace = kubernetes_namespace.argocd.metadata[0].name

  set {
    name  = "appName"
    value = var.app_name
  }
  set {
    name  = "repoURL"
    value = var.app_repo_url
  }
  set {
    name  = "targetRevision"
    value = var.app_repo_revision
  }
  set {
    name  = "chartPath"
    value = var.app_chart_path
  }
  set {
    name  = "destinationNamespace"
    value = var.app_destination_namespace
  }
  set_sensitive {
    name  = "repoCredentials.username"
    value = var.app_repo_credentials_username
  }
  set_sensitive {
    name  = "repoCredentials.password"
    value = var.app_repo_credentials_password
  }

  depends_on = [helm_release.argocd]
}
