data "aws_iam_policy_document" "monitoring" {
  statement {
    sid    = "ManageCloudWatch"
    effect = "Allow"

    actions = [
      "cloudwatch:DescribeAlarms",
      "cloudwatch:PutMetricAlarm",
      "cloudwatch:DeleteAlarms",
      "cloudwatch:GetDashboard",
      "cloudwatch:PutDashboard",
      "cloudwatch:DeleteDashboards",
      "cloudwatch:ListDashboards",
      "cloudwatch:ListTagsForResource",
      "cloudwatch:TagResource",
      "cloudwatch:UntagResource"
    ]

    resources = ["*"]
  }

  statement {
    sid    = "ManageLogGroups"
    effect = "Allow"

    actions = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:DescribeLogGroups",
      "logs:PutRetentionPolicy",
      "logs:DeleteRetentionPolicy",
      "logs:AssociateKmsKey",
      "logs:DisassociateKmsKey",
      "logs:ListTagsForResource",
      "logs:TagResource",
      "logs:UntagResource",
      "logs:ListTagsLogGroup",
      "logs:TagLogGroup",
      "logs:UntagLogGroup"
    ]

    resources = ["*"]
  }
}

resource "aws_iam_policy" "monitoring" {
  name        = "terraform-production-monitoring"
  description = "Manage Terraform CloudWatch alarms, dashboards and log groups."

  policy = data.aws_iam_policy_document.monitoring.json

  tags = {
    Project     = "terraform-devops"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "monitoring" {
  role       = aws_iam_role.github_actions_production.name
  policy_arn = aws_iam_policy.monitoring.arn
}
