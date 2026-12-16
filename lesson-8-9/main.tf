provider "aws" {
  region = var.aws_region
}

module "vpc" {
  source             = "./modules/vpc"
  vpc_name           = "devops-rnn-vpc-lesson8-9"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = var.availability_zones

  public_subnet_extra_tags = {
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/elb"                    = "1"
  }
  private_subnet_extra_tags = {
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/internal-elb"           = "1"
  }
}

module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "devops-rnn-ecr-lesson8-9"
  scan_on_push = true
}

module "eks" {
  source             = "./modules/eks"
  cluster_name       = var.cluster_name
  kubernetes_version = var.kubernetes_version
  public_subnet_ids  = module.vpc.public_subnet_ids
  private_subnet_ids = module.vpc.private_subnet_ids
  node_instance_type = var.node_instance_type
  node_desired_size  = var.node_desired_size
  node_min_size      = var.node_min_size
  node_max_size      = var.node_max_size
}

module "jenkins" {
  source                 = "./modules/jenkins"
  cluster_name           = module.eks.cluster_name
  cluster_endpoint       = module.eks.cluster_endpoint
  cluster_ca_certificate = module.eks.cluster_certificate_authority_data
  namespace              = var.jenkins_namespace
  chart_version          = var.jenkins_chart_version
  admin_user             = var.jenkins_admin_user
  admin_password         = var.jenkins_admin_password
  service_type           = var.jenkins_service_type
}

module "argo_cd" {
  source                        = "./modules/argo_cd"
  cluster_name                  = module.eks.cluster_name
  cluster_endpoint              = module.eks.cluster_endpoint
  cluster_ca_certificate        = module.eks.cluster_certificate_authority_data
  namespace                     = var.argocd_namespace
  chart_version                 = var.argocd_chart_version
  server_service_type           = var.argocd_server_service_type
  app_name                      = var.argocd_app_name
  app_repo_url                  = var.helm_chart_repo_url
  app_repo_revision             = var.helm_chart_repo_branch
  app_chart_path                = var.helm_chart_path
  app_destination_namespace     = var.django_app_namespace
  app_repo_credentials_username = var.helm_chart_repo_username
  app_repo_credentials_password = var.helm_chart_repo_token
}
