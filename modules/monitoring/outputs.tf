output "dashboard_name" {
  description = "Name of the CloudWatch dashboard."
  value       = aws_cloudwatch_dashboard.app.dashboard_name
}

output "dashboard_arn" {
  description = "ARN of the CloudWatch dashboard."
  value       = aws_cloudwatch_dashboard.app.dashboard_arn
}

output "alarm_names" {
  description = "Names of the CloudWatch alarms created by this module."
  value = [
    aws_cloudwatch_metric_alarm.high_ec2_cpu.alarm_name,
    aws_cloudwatch_metric_alarm.unhealthy_alb_targets.alarm_name,
    aws_cloudwatch_metric_alarm.alb_5xx_errors.alarm_name,
    aws_cloudwatch_metric_alarm.target_5xx_errors.alarm_name,
    aws_cloudwatch_metric_alarm.insufficient_asg_capacity.alarm_name
  ]
}
