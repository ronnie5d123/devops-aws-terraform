output "certificate_arn" {
  description = "ARN of the requested ACM certificate."
  value       = aws_acm_certificate.app.arn
}

output "certificate_domain_name" {
  description = "Domain name requested for the ACM certificate."
  value       = aws_acm_certificate.app.domain_name
}

output "domain_validation_options" {
  description = "ACM DNS validation records to add manually to the domain's DNS provider."
  value       = aws_acm_certificate.app.domain_validation_options
}

output "validated_certificate_arn" {
  description = "ARN of the validated ACM certificate, or null when validation is disabled."
  value       = var.enable_validation ? aws_acm_certificate_validation.app[0].certificate_arn : null
}
