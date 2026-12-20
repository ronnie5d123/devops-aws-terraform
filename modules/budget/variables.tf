variable "project_name" {
  description = "Project identifier used to name the AWS budget."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.project_name))
    error_message = "The project name must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "environment" {
  description = "Environment identifier used to name the AWS budget."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.environment))
    error_message = "The environment must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "budget_notification_email" {
  description = "Email address that receives actual and forecasted budget notifications."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", var.budget_notification_email))
    error_message = "The budget notification email must be a valid email address."
  }
}
