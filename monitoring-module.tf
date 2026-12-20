module "monitoring" {
  source = "./modules/monitoring"

  project_name           = var.project_name
  environment            = var.environment
  alb_arn                = module.load_balancer.alb_arn
  target_group_arn       = module.load_balancer.target_group_arn
  autoscaling_group_name = module.compute.autoscaling_group_name

  alarm_sns_topic_arn = aws_sns_topic.monitoring.arn
  asg_min_capacity    = var.asg_min_size

  depends_on = [
    aws_sns_topic_policy.monitoring
  ]
}