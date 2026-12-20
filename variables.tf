variable "public_key" {
  description = "Public SSH key used for EC2 access"
  type        = string
  sensitive   = true
}

variable "enable_nat_gateway" {
  description = "Whether to enable optional outbound internet connectivity for the private subnets through a NAT Gateway."
  type        = bool
  default     = true
}

variable "aws_region" {
  description = "AWS region for the application infrastructure."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = length(trimspace(var.aws_region)) > 0
    error_message = "The AWS region must not be empty."
  }
}

variable "project_name" {
  description = "Project identifier used in resource tags and names."
  type        = string
  default     = "terraform-devops"

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.project_name))
    error_message = "The project name must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "environment" {
  description = "Environment identifier used in resource tags and names."
  type        = string
  default     = "dev"

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.environment))
    error_message = "The environment must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the application VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition = can(cidrnetmask(var.vpc_cidr)) && try(
      tonumber(split("/", var.vpc_cidr)[1]) >= 16 &&
      tonumber(split("/", var.vpc_cidr)[1]) <= 20 &&
      can(cidrsubnet(var.vpc_cidr, 8, 12)),
      false
    )
    error_message = "The VPC CIDR must be valid IPv4 with a /16 to /20 prefix so the derived subnets use AWS-supported /24 to /28 sizes."
  }
}

variable "bucket_name" {
  description = "Globally unique S3 bucket name for application storage."
  type        = string
  default     = "devops-aws-project-pranav"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "The bucket name must be 3 to 63 characters, use lowercase letters, numbers, or hyphens, and start and end with a letter or number."
  }
}

variable "enable_https" {
  description = "Controls ACM DNS validation and HTTPS listener creation."
  type        = bool
  default     = false
}

variable "budget_notification_email" {
  description = "Email address that receives AWS Budget cost notifications."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", var.budget_notification_email))
    error_message = "The budget notification email must be a valid email address."
  }
}

variable "asg_min_size" {
  description = "Minimum number of EC2 instances in the Auto Scaling group."
  type        = number
  default     = 2

  validation {
    condition     = var.asg_min_size >= 1 && floor(var.asg_min_size) == var.asg_min_size
    error_message = "The minimum ASG size must be a positive integer."
  }
}

variable "asg_desired_capacity" {
  description = "Desired number of EC2 instances in the Auto Scaling group."
  type        = number
  default     = 2

  validation {
    condition     = var.asg_desired_capacity >= var.asg_min_size && floor(var.asg_desired_capacity) == var.asg_desired_capacity
    error_message = "Desired capacity must be an integer greater than or equal to the minimum size."
  }
}

variable "asg_max_size" {
  description = "Maximum number of EC2 instances in the Auto Scaling group."
  type        = number
  default     = 4

  validation {
    condition     = var.asg_max_size >= var.asg_desired_capacity && floor(var.asg_max_size) == var.asg_max_size
    error_message = "Maximum size must be an integer greater than or equal to desired capacity."
  }
}

variable "enable_alb_deletion_protection" {
  description = "Enable deletion protection for the application load balancer."
  type        = bool
  default     = false
}

variable "alb_access_logs_bucket" {
  description = "Optional existing S3 bucket configured to receive ALB access logs."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.alb_access_logs_bucket == null ? true : length(trimspace(var.alb_access_logs_bucket)) > 0
    error_message = "The ALB access logs bucket must be null or a non-empty string."
  }
}

variable "availability_zones" {
  description = "Two distinct Availability Zones for the application infrastructure."
  type        = list(string)

  default = [
    "us-east-1a",
    "us-east-1b"
  ]

  validation {
    condition = (
      length(var.availability_zones) == 2 &&
      length(distinct(var.availability_zones)) == 2 &&
      alltrue([for az in var.availability_zones : length(trimspace(az)) > 0])
    )

    error_message = "Exactly two distinct, non-empty Availability Zones must be provided."
  }
}