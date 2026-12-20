output "log_group_names" {
  description = "CloudWatch log group names keyed by collected log source."
  value = {
    for key, log_group in aws_cloudwatch_log_group.app : key => log_group.name
  }
}

output "log_group_arns" {
  description = "CloudWatch log group ARNs keyed by collected log source."
  value = {
    for key, log_group in aws_cloudwatch_log_group.app : key => log_group.arn
  }
}

output "vpc_flow_log_group_arn" {
  description = "ARN of the dedicated VPC Flow Logs CloudWatch log group."
  value       = aws_cloudwatch_log_group.vpc_flow_logs.arn
}
