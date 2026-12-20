output "autoscaling_group_name" {
  description = "Name of the application Auto Scaling group."
  value       = aws_autoscaling_group.app.name
}

output "autoscaling_group_arn" {
  description = "ARN of the application Auto Scaling group."
  value       = aws_autoscaling_group.app.arn
}

output "launch_template_id" {
  description = "ID of the application launch template."
  value       = aws_launch_template.app.id
}

output "instance_id" {
  description = "Temporary compatibility output; null because the Auto Scaling group has no single stable instance ID."
  value       = null
}

output "public_ip" {
  description = "Temporary compatibility output; null because instances are private and have no public IP."
  value       = null
}
