terraform {
  backend "s3" {
    bucket       = "terraform-devops-state-2b6b96b290f32572"
    key          = "devops-aws-terraform/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
