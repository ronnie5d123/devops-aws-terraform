variable "private_subnet_ids" {
  description = "IDs of at least two private subnets for the Auto Scaling group."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "At least two private subnet IDs must be provided."
  }
}

variable "instance_profile_name" {
  description = "Name of the IAM instance profile attached to EC2 instances."
  type        = string
}

variable "ec2_security_group_id" {
  description = "ID of the EC2 security group managed by the security module."
  type        = string
}

variable "target_group_arn" {
  description = "ARN of the load balancer target group attached to the Auto Scaling group."
  type        = string

  validation {
    condition     = length(trimspace(var.target_group_arn)) > 0
    error_message = "The target group ARN must not be empty."
  }
}

variable "log_group_names" {
  description = "CloudWatch log group names used by the instance CloudWatch Agent."
  type = object({
    messages     = string
    cloud_init   = string
    nginx_access = string
    nginx_error  = string
  })
}

variable "project_name" {
  description = "Project identifier used to name and tag compute resources."
  type        = string
}

variable "environment" {
  description = "Environment identifier used to name and tag compute resources."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type used by the launch template."
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Minimum number of EC2 instances in the Auto Scaling group."
  type        = number
  default     = 2

  validation {
    condition     = var.min_size > 0
    error_message = "The minimum capacity must be greater than zero."
  }
}

variable "desired_capacity" {
  description = "Desired number of EC2 instances in the Auto Scaling group."
  type        = number
  default     = 2

  validation {
    condition     = var.desired_capacity > 0 && var.min_size <= var.desired_capacity
    error_message = "The desired capacity must be greater than zero and at least the minimum capacity."
  }
}

variable "max_size" {
  description = "Maximum number of EC2 instances in the Auto Scaling group."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= var.desired_capacity
    error_message = "The maximum capacity must be greater than or equal to the desired capacity."
  }
}
