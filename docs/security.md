# Security Controls

## Identity and Access

Application IAM resources are separated from the application infrastructure state. GitHub OIDC provides a foundation for temporary AWS authentication.

The deployment IAM policy scopes PassRole to named application roles and the intended AWS services. Review these policies when changing project or environment names.

## Network Security

- Application instances run in private subnets.
- Security groups restrict application traffic.
- The ALB is the public entry point.
- VPC Flow Logs capture rejected traffic.

## Compute Security

- IMDSv2 is required.
- EBS root volumes are encrypted.
- Instance access uses IAM and Systems Manager integration.

## Storage Security

- S3 public access blocking.
- Server-side encryption.
- Object versioning.
- Ownership enforcement.
- HTTPS-only bucket access.
- Terraform destruction protection for protected buckets.

## Terraform State

Remote state uses a separate encrypted, versioned S3 backend with native state locking. Never commit state files, credentials or saved plans.

## CI Security

GitHub Actions performs Terraform validation, TFLint and Checkov scanning. Checkov is configured as soft-fail, so findings require review.

## Limitations

- The upgraded architecture has not been validated end-to-end in AWS.
- HTTPS is disabled by default.
- A shared NAT Gateway is a single outbound dependency.
- S3 versioning is not cross-region or cross-account backup.
- Deployment policies and notification settings require review before use.

See [backup and recovery](backup-and-recovery.md).
