variable "vpc_id" {
  description = "ID of the VPC for the ALB target group."
  type        = string

  validation {
    condition     = length(trimspace(var.vpc_id)) > 0
    error_message = "The VPC ID must not be empty."
  }
}

variable "public_subnet_ids" {
  description = "IDs of at least two public subnets for the internet-facing ALB."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2 && alltrue([for subnet_id in var.public_subnet_ids : length(trimspace(subnet_id)) > 0])
    error_message = "At least two non-empty public subnet IDs must be provided."
  }
}

variable "alb_security_group_id" {
  description = "ID of the ALB security group managed by the security module."
  type        = string

  validation {
    condition     = length(trimspace(var.alb_security_group_id)) > 0
    error_message = "The ALB security group ID must not be empty."
  }
}

variable "certificate_arn" {
  description = "ARN of the ACM certificate used by the HTTPS listener."
  type        = string

  validation {
    condition     = length(trimspace(var.certificate_arn)) > 0
    error_message = "The ACM certificate ARN must not be empty."
  }
}

variable "enable_https_listener" {
  description = "Whether to create the HTTPS listener."
  type        = bool
  default     = false
}

variable "project_name" {
  description = "Project identifier used to derive ALB and target group names and tags."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.project_name))
    error_message = "The project name must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "environment" {
  description = "Environment identifier used to derive ALB and target group names and tags."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.environment))
    error_message = "The environment must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "enable_deletion_protection" {
  description = "Whether to enable deletion protection for the ALB."
  type        = bool
  default     = false
}

variable "access_logs_bucket" {
  description = "Optional existing S3 bucket for ALB access logs. The bucket and its policy are not managed by this module."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.access_logs_bucket == null ? true : length(trimspace(var.access_logs_bucket)) > 0
    error_message = "If provided, the ALB access logs bucket name must not be empty."
  }
}
