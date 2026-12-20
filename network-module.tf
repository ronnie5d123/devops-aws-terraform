module "network" {
  source = "./modules/network"

  vpc_cidr           = var.vpc_cidr
  project_name       = var.project_name
  environment        = var.environment
  enable_nat_gateway = var.enable_nat_gateway
  availability_zones = var.availability_zones

  flow_log_group_arn = module.observability.vpc_flow_log_group_arn
  flow_logs_role_arn = data.aws_iam_role.vpc_flow_logs.arn
}