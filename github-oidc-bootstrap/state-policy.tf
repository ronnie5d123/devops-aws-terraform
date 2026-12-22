data "aws_partition" "current" {}

locals {
  state_bucket_arn = "arn:${data.aws_partition.current.partition}:s3:::terraform-devops-state-2b6b96b290f32572"
  state_key        = "devops-aws-terraform/terraform.tfstate"
}

data "aws_iam_policy_document" "terraform_state" {
  statement {
    sid       = "ListStateBucket"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [local.state_bucket_arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values = [
        local.state_key,
        "${local.state_key}.tflock"
      ]
    }
  }

  statement {
    sid    = "ReadWriteInfrastructureState"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]

    resources = [
      "${local.state_bucket_arn}/${local.state_key}"
    ]
  }

  statement {
    sid    = "ManageStateLock"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]

    resources = [
      "${local.state_bucket_arn}/${local.state_key}.tflock"
    ]
  }
}

resource "aws_iam_role_policy" "terraform_state" {
  name   = "terraform-infrastructure-state-access"
  role   = aws_iam_role.github_actions_production.id
  policy = data.aws_iam_policy_document.terraform_state.json
}
