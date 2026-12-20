variable "aws_account_id" {
  description = "The 12-digit AWS account ID in which the application IAM resources will be managed."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must contain exactly 12 digits."
  }
}

variable "aws_region" {
  description = "AWS region used by the application infrastructure."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name used to construct IAM resource names."
  type        = string
  default     = "terraform-devops"

  validation {
    condition     = can(regex("^[a-zA-Z0-9_-]+$", var.project_name))
    error_message = "project_name may contain only letters, numbers, underscores, and hyphens."
  }
}

variable "environment" {
  description = "Environment name used to construct IAM resource names."
  type        = string
  default     = "dev"

  validation {
    condition     = can(regex("^[a-zA-Z0-9_-]+$", var.environment))
    error_message = "environment may contain only letters, numbers, underscores, and hyphens."
  }
}

variable "flow_log_arn" {
  description = "Optional exact VPC Flow Log ARN."
  type        = string
  default     = ""

  validation {
    condition = (
      var.flow_log_arn == "" ||
      try(
        can(regex("^arn:[^:]+:ec2:[^:]+:[0-9]{12}:vpc-flow-log/fl-[0-9a-f]+$", var.flow_log_arn)) &&
        split(":", var.flow_log_arn)[3] == var.aws_region &&
        split(":", var.flow_log_arn)[4] == var.aws_account_id,
        false
      )
    )

    error_message = "flow_log_arn must be empty or an exact VPC Flow Log ARN belonging to the configured AWS account and region."
  }
}