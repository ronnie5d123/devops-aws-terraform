data "aws_iam_policy_document" "acm" {
  statement {
    sid    = "RequestCertificate"
    effect = "Allow"

    actions = [
      "acm:RequestCertificate",
      "acm:ListCertificates"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-1"]
    }
  }

  statement {
    sid    = "ManageCertificates"
    effect = "Allow"

    actions = [
      "acm:DescribeCertificate",
      "acm:GetCertificate",
      "acm:DeleteCertificate",
      "acm:UpdateCertificateOptions",
      "acm:ListTagsForCertificate",
      "acm:AddTagsToCertificate",
      "acm:RemoveTagsFromCertificate"
    ]

    resources = [
      "arn:${data.aws_partition.current.partition}:acm:us-east-1:${data.aws_caller_identity.current.account_id}:certificate/*"
    ]
  }
}

resource "aws_iam_policy" "acm" {
  name        = "terraform-production-acm"
  description = "Manage Terraform ACM certificates."

  policy = data.aws_iam_policy_document.acm.json

  tags = {
    Project     = "terraform-devops"
    Environment = "production"
    ManagedBy   = "Terraform"
  }
}

resource "aws_iam_role_policy_attachment" "acm" {
  role       = aws_iam_role.github_actions_production.name
  policy_arn = aws_iam_policy.acm.arn
}
