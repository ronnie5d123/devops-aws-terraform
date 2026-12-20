variable "vpc_id" {
  description = "ID of the VPC for the security groups."
  type        = string
}

variable "project_name" {
  description = "Project identifier used in security group names and tags."
  type        = string
}

variable "environment" {
  description = "Environment identifier used in security group names and tags."
  type        = string
}

variable "enable_https" {
  description = "Whether to allow HTTPS traffic to the ALB"
  type        = bool
  default     = false
}
