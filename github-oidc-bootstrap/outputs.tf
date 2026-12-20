output "github_oidc_provider_arn" {
  description = "ARN of the GitHub Actions OIDC provider."
  value       = aws_iam_openid_connect_provider.github.arn
}

output "github_actions_production_role_arn" {
  description = "ARN of the permissionless GitHub Actions production role."
  value       = aws_iam_role.github_actions_production.arn
}
