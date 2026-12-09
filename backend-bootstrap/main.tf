locals {
  aws_region = "us-east-1"
}

# Add a random suffix so the bucket name is globally unique.
resource "random_id" "bucket_suffix" {
  byte_length = 8
}

# This bucket is a bootstrap resource; protect it from accidental Terraform deletion.
resource "aws_s3_bucket" "terraform_state" {
  bucket        = "terraform-devops-state-${random_id.bucket_suffix.hex}"
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name        = "terraform-devops-state"
    Purpose     = "Terraform remote-state bootstrap"
    Project     = "terraform-devops"
    Environment = "dev"
  }
}

resource "aws_s3_bucket_ownership_controls" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
