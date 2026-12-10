variable "public_key" {
  description = "Public SSH key used for EC2 access"
  type        = string
  sensitive   = true
}

variable "enable_nat_gateway" {
  description = "Whether to enable optional outbound internet connectivity for the private subnets through a NAT Gateway."
  type        = bool
  default     = false
}