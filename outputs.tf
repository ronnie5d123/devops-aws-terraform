output "vpc_id" {
  description = "ID of the project VPC."
  value       = module.network.vpc_id
}

output "s3_bucket_name" {
  description = "Name of the application S3 bucket."
  value       = module.storage.bucket_name
}

output "vpc_flow_log_arn" {
  description = "ARN of the VPC Flow Log."
  value       = module.network.flow_log_arn
}

output "alb_dns_name" {
  description = "DNS name of the application load balancer."
  value       = module.load_balancer.alb_dns_name
}

output "alb_arn" {
  description = "ARN of the application load balancer."
  value       = module.load_balancer.alb_arn
}

output "target_group_arn" {
  description = "ARN of the application target group."
  value       = module.load_balancer.target_group_arn
}

output "autoscaling_group_name" {
  description = "Name of the application Auto Scaling group."
  value       = module.compute.autoscaling_group_name
}

output "autoscaling_group_arn" {
  description = "ARN of the application Auto Scaling group."
  value       = module.compute.autoscaling_group_arn
}

output "launch_template_id" {
  description = "ID of the application launch template."
  value       = module.compute.launch_template_id
}