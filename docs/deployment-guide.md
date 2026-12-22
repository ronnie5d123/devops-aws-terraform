# Deployment Guide

## Prerequisites

- Terraform 1.10 or later.
- AWS CLI and an authorized AWS identity.
- Access to the target AWS account.
- A valid budget notification email.
- Review of expected AWS costs.

## Deployment Order

1. Bootstrap or reuse the remote state backend.
2. Configure GitHub OIDC if authenticated CI deployment is required.
3. Provision application IAM resources.
4. Deploy the application infrastructure.
5. Verify application health and monitoring.

## Configuration

The root configuration requires budget_notification_email. Review project_name, environment, aws_region, vpc_cidr and availability_zones before deployment.

Enable HTTPS only after preparing the required domain and ACM DNS validation.

## Validation

```powershell
terraform fmt -check -recursive
terraform init
terraform validate
terraform plan
```

Review the plan before any approved apply. Protect saved plans and state files as sensitive data.

## Verification

Verify ALB target health, ASG capacity, application accessibility, CloudWatch logs and S3 security controls.

## Teardown

Review a destroy plan before removing application infrastructure. Preserve the remote state backend and protected storage resources unless explicitly decommissioning them.

See [IAM migration](iam-state-migration.md) and [backup and recovery](backup-and-recovery.md).
