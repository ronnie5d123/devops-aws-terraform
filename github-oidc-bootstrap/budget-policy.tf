locals {
  application_budget_name = "terraform-devops-dev-monthly-cost"
  application_budget_arn  = "arn:${data.aws_partition.current.partition}:budgets::${data.aws_caller_identity.current.account_id}:budget/${local.application_budget_name}"
}

data "aws_iam_policy_document" "budget" {
  statement {
    sid    = "ManageApplicationBudget"
    effect = "Allow"

    actions = [
      "budgets:ViewBudget",
      "budgets:ModifyBudget",
      "budgets:ListTagsForResource",
      "budgets:TagResource",
      "budgets:UntagResource"
    ]

    resources = [
      local.application_budget_arn
    ]
  }
}

resource "aws_iam_policy" "budget" {
  name        = "terraform-production-budget"
  description = "Manage the application monthly cost budget."

  policy = data.aws_iam_policy_document.budget.json

  tags = {
    Project     = "terraform-devops"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "budget" {
  role       = aws_iam_role.github_actions_production.name
  policy_arn = aws_iam_policy.budget.arn
}
