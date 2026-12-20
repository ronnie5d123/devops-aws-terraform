resource "aws_acm_certificate" "app" {
  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-${var.domain_name}"
    Project     = var.project_name
    Environment = var.environment
  }
}

resource "aws_acm_certificate_validation" "app" {
  count = var.enable_validation ? 1 : 0

  certificate_arn = aws_acm_certificate.app.arn
}
