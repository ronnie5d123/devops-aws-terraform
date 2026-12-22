data "aws_iam_policy_document" "deployment_iam" {
  statement {
    sid    = "ReadApplicationIAM"
    effect = "Allow"

    actions = [
      "iam:GetRole",
      "iam:GetInstanceProfile"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/terraform-devops-dev-ec2-role",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/terraform-devops-dev-vpc-flow-logs-role",
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:instance-profile/terraform-devops-dev-ec2-instance-profile"
    ]
  }

  statement {
    sid     = "PassEC2Role"
    effect  = "Allow"
    actions = ["iam:PassRole"]

    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/terraform-devops-dev-ec2-role"
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ec2.amazonaws.com"]
    }
  }

  statement {
    sid     = "PassFlowLogsRole"
    effect  = "Allow"
    actions = ["iam:PassRole"]

    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/terraform-devops-dev-vpc-flow-logs-role"
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["vpc-flow-logs.amazonaws.com"]
    }
  }

  statement {
    sid    = "CreateELBServiceLinkedRole"
    effect = "Allow"

    actions = [
      "iam:CreateServiceLinkedRole"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/elasticloadbalancing.amazonaws.com/AWSServiceRoleForElasticLoadBalancing"
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values   = ["elasticloadbalancing.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "deployment_iam" {
  name   = "terraform-deployment-iam-access"
  role   = aws_iam_role.github_actions_production.id
  policy = data.aws_iam_policy_document.deployment_iam.json
}
