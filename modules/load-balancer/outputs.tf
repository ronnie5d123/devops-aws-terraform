output "alb_id" {
  description = "ID of the application load balancer."
  value       = aws_lb.app.id
}

output "alb_arn" {
  description = "ARN of the application load balancer."
  value       = aws_lb.app.arn
}

output "alb_dns_name" {
  description = "DNS name assigned to the application load balancer."
  value       = aws_lb.app.dns_name
}

output "alb_hosted_zone_id" {
  description = "Route 53 hosted zone ID associated with the application load balancer."
  value       = aws_lb.app.zone_id
}

output "target_group_arn" {
  description = "ARN of the application target group."
  value       = aws_lb_target_group.app.arn
}

output "target_group_name" {
  description = "Name of the application target group."
  value       = aws_lb_target_group.app.name
}
