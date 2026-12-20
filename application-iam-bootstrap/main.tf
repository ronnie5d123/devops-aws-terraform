data "aws_partition" "current" {}

locals {
  normalized_name_prefix = lower(replace("${var.project_name}-${var.environment}", "_", "-"))
  iam_name_prefix        = trim(substr(local.normalized_name_prefix, 0, 43), "-")

  ec2_log_group_names = [
    "/aws/ec2/${var.project_name}/${var.environment}/messages",
    "/aws/ec2/${var.project_name}/${var.environment}/cloud-init",
    "/aws/ec2/${var.project_name}/${var.environment}/nginx-access",
    "/aws/ec2/${var.project_name}/${var.environment}/nginx-error",
  ]

  ec2_log_group_arns = [
    for name in local.ec2_log_group_names :
    "arn:${data.aws_partition.current.partition}:logs:${var.aws_region}:${var.aws_account_id}:log-group:${name}"
  ]

  flow_logs_role_name = "${trim(substr(local.normalized_name_prefix, 0, 45), "-")}-vpc-flow-logs-role"

  flow_log_group_name = "/aws/vpc-flow-logs/${var.project_name}/${var.environment}"

  flow_log_group_arn = "arn:${data.aws_partition.current.partition}:logs:${var.aws_region}:${var.aws_account_id}:log-group:${local.flow_log_group_name}"

  flow_log_stream_arn = "${local.flow_log_group_arn}:*"

  flow_log_source_arn = var.flow_log_arn != "" ? var.flow_log_arn : "arn:${data.aws_partition.current.partition}:ec2:${var.aws_region}:${var.aws_account_id}:vpc-flow-log/*"
}

module "iam" {
  source = "../modules/iam"

  project_name   = var.project_name
  environment    = var.environment
  log_group_arns = local.ec2_log_group_arns
}

data "aws_iam_policy_document" "vpc_flow_logs_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.aws_account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = [local.flow_log_source_arn]
    }
  }
}

resource "aws_iam_role" "vpc_flow_logs" {
  name               = local.flow_logs_role_name
  assume_role_policy = data.aws_iam_policy_document.vpc_flow_logs_assume_role.json

  tags = {
    Name        = local.flow_logs_role_name
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

data "aws_iam_policy_document" "vpc_flow_logs" {
  statement {
    sid       = "CreateFlowLogGroup"
    effect    = "Allow"
    actions   = ["logs:CreateLogGroup"]
    resources = [local.flow_log_group_arn]
  }

  statement {
    sid       = "DescribeLogGroups"
    effect    = "Allow"
    actions   = ["logs:DescribeLogGroups"]
    resources = ["*"]
  }

  statement {
    sid       = "DescribeFlowLogStreams"
    effect    = "Allow"
    actions   = ["logs:DescribeLogStreams"]
    resources = [local.flow_log_group_arn]
  }

  statement {
    sid    = "WriteFlowLogStreams"
    effect = "Allow"

    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]

    resources = [local.flow_log_stream_arn]
  }
}

resource "aws_iam_role_policy" "vpc_flow_logs" {
  name   = "${local.flow_logs_role_name}-cloudwatch"
  role   = aws_iam_role.vpc_flow_logs.id
  policy = data.aws_iam_policy_document.vpc_flow_logs.json
}
