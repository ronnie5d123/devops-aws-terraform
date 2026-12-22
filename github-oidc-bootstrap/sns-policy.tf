data "aws_iam_policy_document" "sns" {
  statement {
    sid    = "ManageSNSTopics"
    effect = "Allow"

    actions = [
      "sns:CreateTopic",
      "sns:DeleteTopic",
      "sns:GetTopicAttributes",
      "sns:SetTopicAttributes",
      "sns:ListTopics",
      "sns:ListTagsForResource",
      "sns:TagResource",
      "sns:UntagResource",
      "sns:Subscribe",
      "sns:Unsubscribe",
      "sns:GetSubscriptionAttributes",
      "sns:SetSubscriptionAttributes",
      "sns:ListSubscriptionsByTopic"
    ]

    resources = ["*"]
  }
}

resource "aws_iam_policy" "sns" {
  name        = "terraform-production-sns"
  description = "Manage Terraform SNS notification infrastructure."

  policy = data.aws_iam_policy_document.sns.json

  tags = {
    Project     = "terraform-devops"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "sns" {
  role       = aws_iam_role.github_actions_production.name
  policy_arn = aws_iam_policy.sns.arn
}
