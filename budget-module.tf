module "budget" {
  source = "./modules/budget"

  project_name              = var.project_name
  environment               = var.environment
  budget_notification_email = var.budget_notification_email
}
