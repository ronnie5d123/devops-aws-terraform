module "compute" {
  source = "./modules/compute"

  private_subnet_ids    = module.network.private_subnet_ids
  instance_profile_name = data.aws_iam_instance_profile.ec2.name
  ec2_security_group_id = module.security.ec2_security_group_id
  target_group_arn      = module.load_balancer.target_group_arn
  log_group_names       = module.observability.log_group_names
  project_name          = var.project_name
  environment           = var.environment

  min_size         = var.asg_min_size
  desired_capacity = var.asg_desired_capacity
  max_size         = var.asg_max_size

  depends_on = [
    module.observability,
    module.network
  ]
}