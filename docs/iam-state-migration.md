# IAM State Migration Guide

## 1. Purpose

This document describes the separation of privileged IAM resources
from the application infrastructure into a dedicated Terraform
bootstrap root.

The objective is to improve least-privilege access, deployment
security, and separation of responsibilities.

## 2. Architecture

### Application IAM Bootstrap

Directory: application-iam-bootstrap/

Responsibilities:
- EC2 IAM role
- EC2 instance profile
- VPC Flow Logs IAM role
- IAM policies and policy attachments

### Application Infrastructure

Responsibilities:
- VPC and networking
- Application Load Balancer
- Auto Scaling Group
- EC2 instances
- S3 storage
- Monitoring and observability

The application root discovers existing IAM resources using
Terraform AWS data sources.

## 3. Remote State Separation

Application state key:

devops-aws-terraform/terraform.tfstate

Application IAM bootstrap state key:

application-iam-bootstrap/terraform.tfstate

Both use the same secured S3 backend bucket with encryption,
versioning, and state locking.

## 4. Deployment Order

For a fresh environment:

1. Provision the remote state backend.
2. Configure the GitHub OIDC bootstrap.
3. Provision application IAM resources.
4. Deploy application infrastructure.
5. Verify application health and monitoring.

## 5. Existing Environment Migration

Existing IAM resources must not be recreated or imported blindly.

Before migration:

- Confirm current resource ownership.
- Securely back up the relevant Terraform states.
- Ensure no concurrent Terraform operations.
- Identify existing IAM resource names and ARNs.
- Review the destination resource addresses.
- Confirm the intended migration procedure.

## 6. Resource Ownership

Each AWS resource must be managed by exactly one Terraform state.

The application root must not manage IAM resources that belong
to the application IAM bootstrap root.

Removing a resource declaration or moved block does not
automatically transfer ownership between Terraform states.

## 7. Naming Considerations

The new IAM naming convention includes the project name
and environment.

Existing resources may use legacy names.

Name differences can cause replacement or require a separate
migration strategy.

Do not assume existing resources match the new configuration.

## 8. Controlled Migration Procedure

1. Obtain explicit approval for state migration.
2. Prevent concurrent infrastructure deployments.
3. Back up the relevant states securely.
4. Verify existing resource ownership and identifiers.
5. Prepare the destination configuration.
6. Transfer ownership using an approved state migration
   or import-and-removal procedure.
7. Verify that each resource has exactly one owner.
8. Review Terraform plans before applying changes.
9. Validate application access and VPC Flow Logs.

## 9. Rollback

If migration fails:

- Stop further infrastructure changes.
- Identify the current state ownership.
- Restore the appropriate state backup if required.
- Reconcile resource ownership before resuming deployments.

Never restore an old state blindly after infrastructure changes.

## 10. Security Requirements

- Never commit Terraform state files.
- Never commit saved Terraform plans.
- Never expose AWS credentials.
- Restrict privileged IAM bootstrap access.
- Maintain least-privilege deployment permissions.
- Require approval before production-oriented deployments.

## 11. Current Status

The IAM bootstrap separation is implemented in source code.

Actual state ownership and migration requirements remain
unverified.

No state migration or infrastructure deployment has been
performed as part of this source-code refactoring.