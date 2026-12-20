variable "domain_name" {
  description = "Fully qualified domain name for the public ACM certificate."
  type        = string

  validation {
    condition     = length(trimspace(var.domain_name)) > 0
    error_message = "The certificate domain name must not be empty."
  }
}

variable "project_name" {
  description = "Project identifier used to tag the ACM certificate."
  type        = string

  validation {
    condition     = length(trimspace(var.project_name)) > 0
    error_message = "The project name must not be empty."
  }
}

variable "environment" {
  description = "Environment identifier used to tag the ACM certificate."
  type        = string

  validation {
    condition     = length(trimspace(var.environment)) > 0
    error_message = "The environment must not be empty."
  }
}

variable "enable_validation" {
  description = "Whether to wait for ACM DNS validation and certificate issuance."
  type        = bool
  default     = false
}
