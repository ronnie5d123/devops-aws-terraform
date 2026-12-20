
variable "project_name" {
  description = "Name used to identify project resources"
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.project_name))
    error_message = "The project name must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "environment" {
  description = "Deployment environment"
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.environment))
    error_message = "The environment must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "log_group_arns" {
  description = "ARNs of the CloudWatch log groups the EC2 CloudWatch Agent may write to."
  type        = list(string)

  validation {
    condition     = length(var.log_group_arns) == 4 && alltrue([for arn in var.log_group_arns : length(trimspace(arn)) > 0])
    error_message = "Exactly four non-empty CloudWatch log group ARNs must be provided."
  }
}
