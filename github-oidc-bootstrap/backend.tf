terraform {
  backend "s3" {
    key          = "github-actions-oidc/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
