variable "project_name" {
  description = "Project identifier used to name monitoring resources."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.project_name))
    error_message = "The project name must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "environment" {
  description = "Environment identifier used to name monitoring resources."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]*$", var.environment))
    error_message = "The environment must start with a letter or number and contain only letters, numbers, underscores, and hyphens."
  }
}

variable "alb_arn" {
  description = "ARN of the ALB whose metrics are monitored."
  type        = string

  validation {
    condition     = can(regex(":loadbalancer/app/[^/]+/[^/]+$", var.alb_arn))
    error_message = "The ALB ARN must identify an application load balancer."
  }
}

variable "target_group_arn" {
  description = "ARN of the target group whose metrics are monitored."
  type        = string

  validation {
    condition     = can(regex(":targetgroup/[^/]+/[^/]+$", var.target_group_arn))
    error_message = "The target group ARN must identify an ELB target group."
  }
}

variable "autoscaling_group_name" {
  description = "Name of the Auto Scaling group whose metrics are monitored."
  type        = string

  validation {
    condition     = length(trimspace(var.autoscaling_group_name)) > 0
    error_message = "The Auto Scaling group name must not be empty."
  }
}

variable "alarm_sns_topic_arn" {
  description = "SNS topic ARN for CloudWatch alarm notifications."
  type        = string
}

variable "asg_min_capacity" {
  description = "Minimum expected number of instances in service."
  type        = number

  validation {
    condition     = var.asg_min_capacity >= 1 && floor(var.asg_min_capacity) == var.asg_min_capacity
    error_message = "ASG minimum capacity must be a positive integer."
  }
}