output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "eks_cluster_name" {
  value = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "jenkins_namespace" {
  value = module.jenkins.namespace
}

output "jenkins_admin_user" {
  value = module.jenkins.admin_user
}

output "argocd_namespace" {
  value = module.argo_cd.namespace
}

output "argocd_initial_admin_password_command" {
  value = module.argo_cd.initial_admin_password_command
}
