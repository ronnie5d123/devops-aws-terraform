variable "vpc_cidr" {
  description = "CIDR range for the project VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "project_name" {
  description = "Name used to identify project resources"
  type        = string
  default     = "terraform-devops"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

variable "enable_nat_gateway" {
  description = "Whether to enable optional outbound internet connectivity for the private subnets through a NAT Gateway."
  type        = bool
  default     = true
}

variable "flow_log_group_arn" {
  description = "ARN of the CloudWatch log group that receives VPC Flow Logs."
  type        = string

  validation {
    condition     = length(trimspace(var.flow_log_group_arn)) > 0
    error_message = "The VPC Flow Logs destination log group ARN must not be empty."
  }
}
variable "flow_logs_role_arn" {
  description = "ARN of the externally managed IAM role used by VPC Flow Logs."
  type        = string

  validation {
    condition     = length(trimspace(var.flow_logs_role_arn)) > 0
    error_message = "The VPC Flow Logs IAM role ARN must not be empty."
  }
}

variable "availability_zones" {
  description = "Two distinct Availability Zones for public and private subnets."
  type        = list(string)

  validation {
    condition = (
      length(var.availability_zones) == 2 &&
      length(distinct(var.availability_zones)) == 2 &&
      alltrue([for az in var.availability_zones : length(trimspace(az)) > 0])
    )

    error_message = "Exactly two distinct, non-empty Availability Zones must be provided."
  }
}