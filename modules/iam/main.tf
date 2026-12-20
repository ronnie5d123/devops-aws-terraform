
locals {
  normalized_name_prefix = lower(replace("${var.project_name}-${var.environment}", "_", "-"))
  iam_name_prefix        = trim(substr(local.normalized_name_prefix, 0, 43), "-")
  ec2_role_name          = "${local.iam_name_prefix}-ec2-role"
  ec2_instance_profile   = "${local.iam_name_prefix}-ec2-instance-profile"
}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "ec2" {
  name = local.ec2_role_name

  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = {
    Name        = local.ec2_role_name
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "aws_iam_role_policy_attachment" "ec2_ssm" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "cloudwatch_agent_logs" {
  statement {
    sid    = "WriteToConfiguredLogGroups"
    effect = "Allow"

    actions = [
      "logs:CreateLogStream",
      "logs:DescribeLogStreams",
      "logs:PutLogEvents"
    ]

    resources = [
      for arn in var.log_group_arns : "${trimsuffix(arn, ":*")}:*"
    ]
  }
}

resource "aws_iam_role_policy" "cloudwatch_agent_logs" {
  name   = "${local.iam_name_prefix}-cloudwatch-logs"
  role   = aws_iam_role.ec2.id
  policy = data.aws_iam_policy_document.cloudwatch_agent_logs.json
}

resource "aws_iam_instance_profile" "ec2" {
  name = local.ec2_instance_profile
  role = aws_iam_role.ec2.name
}
