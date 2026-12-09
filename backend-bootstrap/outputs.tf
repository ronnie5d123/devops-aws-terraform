output "state_bucket_name" {
  description = "Name of the S3 bucket created for Terraform remote state."
  value       = aws_s3_bucket.terraform_state.bucket
}

output "aws_region" {
  description = "AWS region configured for the bootstrap resources."
  value       = local.aws_region
}

output "suggested_state_key" {
  description = "Suggested object key for the application Terraform state."
  value       = "devops-aws-terraform/terraform.tfstate"
}
