
variable "bucket_name" {
  description = "Globally unique name for the application S3 bucket"
  type        = string

  validation {
    condition     = length(trimspace(var.bucket_name)) > 0
    error_message = "The bucket name must not be empty."
  }
}

variable "project_name" {
  description = "Name used to identify project resources"
  type        = string

  validation {
    condition     = length(trimspace(var.project_name)) > 0
    error_message = "The project name must not be empty."
  }
}

variable "environment" {
  description = "Deployment environment"
  type        = string

  validation {
    condition     = length(trimspace(var.environment)) > 0
    error_message = "The environment must not be empty."
  }
}

variable "noncurrent_version_expiration_days" {
  description = "Number of days before noncurrent object versions expire."
  type        = number
  default     = 90

  validation {
    condition     = var.noncurrent_version_expiration_days > 0 && floor(var.noncurrent_version_expiration_days) == var.noncurrent_version_expiration_days
    error_message = "The noncurrent version expiration period must be a positive whole number of days."
  }
}
