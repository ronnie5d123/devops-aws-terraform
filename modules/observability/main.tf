locals {
  log_group_names = {
    messages     = "/aws/ec2/${var.project_name}/${var.environment}/messages"
    cloud_init   = "/aws/ec2/${var.project_name}/${var.environment}/cloud-init"
    nginx_access = "/aws/ec2/${var.project_name}/${var.environment}/nginx-access"
    nginx_error  = "/aws/ec2/${var.project_name}/${var.environment}/nginx-error"
  }
}

resource "aws_cloudwatch_log_group" "app" {
  for_each = local.log_group_names

  name              = each.value
  retention_in_days = 30

  tags = {
    Name        = each.value
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_cloudwatch_log_group" "vpc_flow_logs" {
  name              = "/aws/vpc-flow-logs/${var.project_name}/${var.environment}"
  retention_in_days = 30

  tags = {
    Name        = "/aws/vpc-flow-logs/${var.project_name}/${var.environment}"
    Project     = var.project_name
    Environment = var.environment
  }
}
