output "ec2_instance_profile_name" {
  description = "Name of the EC2 instance profile used by the application Auto Scaling instances."
  value       = module.iam.instance_profile_name
}

output "ec2_iam_role_arn" {
  description = "ARN of the EC2 IAM role."
  value       = module.iam.iam_role_arn
}

output "vpc_flow_logs_role_name" {
  description = "Name of the IAM role assumed by the VPC Flow Logs service."
  value       = aws_iam_role.vpc_flow_logs.name
}

output "vpc_flow_logs_role_arn" {
  description = "ARN of the IAM role assumed by the VPC Flow Logs service."
  value       = aws_iam_role.vpc_flow_logs.arn
}

output "vpc_flow_log_group_arn" {
  description = "ARN of the CloudWatch log group receiving VPC Flow Logs."
  value       = local.flow_log_group_arn
}
