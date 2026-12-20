module "load_balancer" {
  source = "./modules/load-balancer"

  vpc_id                = module.network.vpc_id
  public_subnet_ids     = module.network.public_subnet_ids
  alb_security_group_id = module.security.alb_security_group_id

  certificate_arn       = var.enable_https ? module.acm.validated_certificate_arn : module.acm.certificate_arn
  enable_https_listener = var.enable_https

  enable_deletion_protection = var.enable_alb_deletion_protection
  access_logs_bucket         = var.alb_access_logs_bucket

  project_name = var.project_name
  environment  = var.environment
}