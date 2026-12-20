variable "project_name" {
  description = "Project identifier used in CloudWatch log group names and tags."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.project_name))
    error_message = "The project name must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "environment" {
  description = "Environment identifier used in CloudWatch log group names and tags."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.environment))
    error_message = "The environment must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}
