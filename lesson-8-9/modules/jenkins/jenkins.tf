resource "kubernetes_namespace" "jenkins" {
  metadata {
    name = var.namespace
  }
}

resource "kubernetes_cluster_role_binding" "jenkins_agents" {
  metadata {
    name = "${var.namespace}-agents"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = "edit"
  }

  subject {
    kind      = "ServiceAccount"
    name      = "jenkins"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }
}

resource "helm_release" "jenkins" {
  name       = "jenkins"
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = var.chart_version
  namespace  = kubernetes_namespace.jenkins.metadata[0].name

  values = [
    templatefile("${path.module}/values.yaml", {
      service_type = var.service_type
      admin_user   = var.admin_user
    })
  ]

  set_sensitive {
    name  = "controller.admin.password"
    value = var.admin_password
  }

  depends_on = [kubernetes_cluster_role_binding.jenkins_agents]
}
