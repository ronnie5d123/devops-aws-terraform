data "aws_iam_policy_document" "network_compute_read" {
  statement {
    sid    = "ReadEC2Infrastructure"
    effect = "Allow"

    actions = [
      "ec2:Describe*"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-1"]
    }
  }

  statement {
    sid    = "ReadAmazonLinuxAMI"
    effect = "Allow"

    actions = [
      "ssm:GetParameter",
      "ssm:GetParameters"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:ssm:us-east-1::parameter/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
    ]
  }
}

resource "aws_iam_policy" "network_compute_read" {
  name        = "terraform-production-network-compute-read"
  description = "Read-only discovery permissions for Terraform networking and compute."

  policy = data.aws_iam_policy_document.network_compute_read.json

  tags = {
    Project     = "terraform-devops"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "network_compute_read" {
  role       = aws_iam_role.github_actions_production.name
  policy_arn = aws_iam_policy.network_compute_read.arn
}
