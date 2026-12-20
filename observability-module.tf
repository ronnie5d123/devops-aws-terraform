module "observability" {
  source = "./modules/observability"

  project_name = var.project_name
  environment  = var.environment
}
