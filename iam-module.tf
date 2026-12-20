locals {
  iam_name_prefix = trim(
    substr(lower(replace("${var.project_name}-${var.environment}", "_", "-")), 0, 43),
    "-"
  )

  flow_logs_role_name = "${trim(substr(lower(replace("${var.project_name}-${var.environment}", "_", "-")), 0, 45), "-")}-vpc-flow-logs-role"
}

data "aws_iam_instance_profile" "ec2" {
  name = "${local.iam_name_prefix}-ec2-instance-profile"
}

data "aws_iam_role" "vpc_flow_logs" {
  name = local.flow_logs_role_name
}
