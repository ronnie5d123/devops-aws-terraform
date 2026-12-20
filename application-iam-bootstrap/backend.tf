terraform {
  backend "s3" {
    key          = "application-iam-bootstrap/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
