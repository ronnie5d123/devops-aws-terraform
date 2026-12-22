data "aws_iam_policy_document" "autoscaling" {
  statement {
    sid    = "ManageAutoScaling"
    effect = "Allow"

    actions = [
      "autoscaling:CreateAutoScalingGroup",
      "autoscaling:UpdateAutoScalingGroup",
      "autoscaling:DeleteAutoScalingGroup",
      "autoscaling:DescribeAutoScalingGroups",
      "autoscaling:DescribeAutoScalingInstances",
      "autoscaling:DescribeScalingActivities",
      "autoscaling:DescribeTags",
      "autoscaling:DescribeInstanceRefreshes",
      "autoscaling:StartInstanceRefresh",
      "autoscaling:CancelInstanceRefresh",
      "autoscaling:CreateOrUpdateTags",
      "autoscaling:DeleteTags",
      "autoscaling:PutScalingPolicy",
      "autoscaling:DeletePolicy",
      "autoscaling:DescribePolicies"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-1"]
    }
  }
}

resource "aws_iam_policy" "autoscaling" {
  name        = "terraform-production-autoscaling"
  description = "Manage Terraform Auto Scaling infrastructure."

  policy = data.aws_iam_policy_document.autoscaling.json

  tags = {
    Project     = "terraform-devops"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "autoscaling" {
  role       = aws_iam_role.github_actions_production.name
  policy_arn = aws_iam_policy.autoscaling.arn
}
