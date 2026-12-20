data "aws_caller_identity" "current" {}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]

  lifecycle {
    precondition {
      condition     = data.aws_caller_identity.current.account_id == var.aws_account_id
      error_message = "The configured AWS provider account must match the explicitly supplied aws_account_id."
    }
  }
}

data "aws_iam_policy_document" "github_actions_trust" {
  statement {
    sid     = "GitHubProductionEnvironmentOnly"
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:ronnie5d123/devops-aws-terraform:environment:production"]
    }
  }
}

resource "aws_iam_role" "github_actions_production" {
  name                 = "github-actions-production-terraform"
  path                 = "/github-actions/"
  description          = "Permissionless GitHub Actions OIDC identity foundation for the production environment."
  assume_role_policy   = data.aws_iam_policy_document.github_actions_trust.json
  max_session_duration = 3600

  tags = {
    Name      = "github-actions-production-terraform"
    ManagedBy = "Terraform"
    Purpose   = "GitHub Actions OIDC identity"
  }
}
