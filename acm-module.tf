module "acm" {
  source = "./modules/acm"

  domain_name       = "devops.fanturecoder.in"
  project_name      = var.project_name
  environment       = var.environment
  enable_validation = var.enable_https
}
