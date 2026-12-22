# Production-Oriented AWS Infrastructure with Terraform

A modular AWS infrastructure platform built with Terraform, implementing cloud architecture, infrastructure automation, security, observability and CI/CD practices.

This project implements production-oriented AWS infrastructure patterns with modular Terraform, security controls, observability and automated infrastructure validation.

## Architecture

## AWS Architecture Diagram


```mermaid
flowchart TB
  GH[GitHub Actions] --> OIDC[AWS OIDC IAM Role]
  OIDC --> TF[Terraform]
  TF --> STATE[(S3 Remote State)]
  TF -. provisions .-> VPC
  USER[Internet Users] --> IGW[Internet Gateway]
  subgraph VPC[AWS VPC]
    subgraph PUBLIC[Public Subnets]
      ALB[Application Load Balancer]
      NAT[NAT Gateway]
    end
    subgraph PRIVATE[Private Subnets - Two Availability Zones]
      ASG[EC2 Auto Scaling Group]
    end
    IGW --> ALB
    ALB --> ASG
    ASG --> NAT
    NAT --> IGW
  end
  ASG --> CW[CloudWatch Metrics and Alarms]
  ALB --> CW
  CW --> SNS[SNS Alarm Notifications]
  BUDGET[AWS Budget] --> EMAIL[Email Notifications]
```

Conceptual infrastructure diagram. The NAT gateway is shared; application resources are provisioned by Terraform. SNS email subscriptions require confirmation.


The infrastructure is designed around a multi-AZ AWS architecture:

- Custom VPC across two Availability Zones
- Public and private subnets
- Internet-facing Application Load Balancer
- EC2 instances deployed in private subnets
- Auto Scaling Group for availability and instance replacement
- Shared NAT Gateway for outbound internet connectivity
- S3 Gateway VPC Endpoint
- CloudWatch monitoring, logging and alarms
- Encrypted SNS notifications
- AWS Budgets cost monitoring
- Optional HTTPS using ACM
- Remote Terraform state with native state locking
- GitHub Actions infrastructure validation
- GitHub OIDC authentication foundation

## Infrastructure Components

### Networking

- VPC with configurable CIDR
- Two public subnets
- Two private subnets
- Internet Gateway
- Shared NAT Gateway
- Public and private route tables
- Security groups
- VPC Flow Logs
- S3 Gateway VPC Endpoint

### Compute

- Amazon Linux 2023
- EC2 Launch Template
- Private EC2 instances without public IP addresses
- Auto Scaling Group
- Nginx web server
- CloudWatch Agent
- IMDSv2 enforcement
- Encrypted gp3 EBS volumes
- ELB-based instance health checks

Default Auto Scaling capacity:

| Setting | Value |
|---|---|
| Minimum | 2 |
| Desired | 2 |
| Maximum | 4 |
| Health check | ELB |
| Grace period | 300 seconds |

The Auto Scaling Group supports instance replacement and capacity management. Dynamic scaling policies can be added as a future enhancement.

### Load Balancing

- Internet-facing Application Load Balancer
- HTTP listener
- Optional HTTPS listener with ACM certificate
- HTTP-to-HTTPS redirection when HTTPS is enabled
- Target group health checks
- Optional ALB access logging
- Configurable deletion protection

### Security

- Private application instances
- Security group-based traffic restrictions
- IMDSv2 required
- Encrypted EBS volumes
- IAM instance profiles
- AWS Systems Manager integration
- S3 public access blocking
- S3 server-side encryption
- S3 versioning
- Encrypted SNS notifications
- GitHub OIDC authentication foundation

### Observability

CloudWatch collects application and infrastructure logs, including:

- System messages
- Cloud-init output
- Nginx access logs
- Nginx error logs
- VPC Flow Logs

Default log retention: 30 days.

CloudWatch alarms cover:

- High EC2 CPU utilization
- Unhealthy ALB targets
- ALB HTTP 5xx errors
- Target HTTP 5xx errors
- Insufficient in-service ASG instances

Alarm notifications are published to an encrypted SNS topic. Email subscriptions require confirmation.

### Cost Monitoring

An AWS Budget monitors monthly costs with actual and forecasted spending notifications.

The default monthly budget is USD 50.

A budget is a notification mechanism, not a hard spending limit.

## Project Structure

```text
.
├── modules/
│   ├── network/
│   ├── compute/
│   ├── load-balancer/
│   ├── iam/
│   ├── storage/
│   ├── observability/
│   ├── monitoring/
│   └── budget/
├── backend-bootstrap/
├── application-iam-bootstrap/
├── github-oidc-bootstrap/
├── docs/
│   └── evidence/
├── .github/
│   └── workflows/
├── main.tf
├── providers.tf
├── variables.tf
├── outputs.tf
└── README.md
```

## Prerequisites

- Terraform 1.10 or later
- AWS CLI
- AWS account with appropriate permissions
- Git
- An SSH public key
- A valid email address for notifications

The project has been developed using Terraform 1.15.8 and AWS provider 6.66.0.

Default AWS region: us-east-1.

## Terraform State

Remote state is stored in a dedicated S3 backend.

The backend includes:

- S3 versioning
- Server-side encryption
- Public access blocking
- Native S3 state locking
- Terraform deletion protection for the bootstrap bucket

The backend bootstrap resources are managed separately.

Preserve the bootstrap state securely. Do not commit Terraform state files to Git.

## Deployment Workflow

### 1. Configure AWS credentials

Configure an authorized AWS CLI profile and verify the active identity:

```powershell
aws sts get-caller-identity
```

### 2. Bootstrap remote state

Initialize and review the backend-bootstrap configuration before creating any resources.

Existing deployments must reuse the existing backend and its corresponding state. Do not recreate bootstrap resources without reviewing ownership and state.

### 3. Configure variables

Provide the required variables:

- budget_notification_email

Optional configuration includes:

- project_name
- environment
- vpc_cidr
- availability_zones
- instance_type
- enable_https

Never commit private SSH keys, credentials or sensitive Terraform variable files.

### 4. Initialize Terraform

```powershell
terraform init
```

### 5. Validate configuration

```powershell
terraform fmt -recursive
terraform validate
```

### 6. Review the execution plan

```powershell
terraform plan
```

Review all proposed changes, costs and security implications before applying.

### 7. Deploy

After reviewing and approving the execution plan:

```powershell
terraform apply
```

### 8. Verify

```powershell
terraform output
```

Verify:

- ALB DNS endpoint
- Target group health
- EC2 instance health
- Auto Scaling Group capacity
- CloudWatch logs and alarms
- SNS email subscription confirmation
- S3 security settings


### Bootstrap prerequisites

Before deploying the root infrastructure, prepare the following layers:

1. `backend-bootstrap` — provision or reuse the remote state backend.
2. `application-iam-bootstrap` — provision the EC2 instance profile and VPC Flow Logs IAM role.
3. `github-oidc-bootstrap` — configure GitHub OIDC identity and deployment permissions.

Initialize and review each bootstrap configuration separately using an authorized AWS identity. Configure the appropriate backend and required variables before applying.

Use consistent project names, environment names, AWS account IDs and regions across all layers.

The OIDC configuration provides an authentication foundation. Automated deployment is not currently enabled in the CI workflow.

### Monitoring encryption

The optional customer-managed KMS key configuration has been removed to reduce ongoing infrastructure costs. SNS encryption and subscription settings should be verified before deployment.

## CI/CD

GitHub Actions provides infrastructure validation through:

- Terraform formatting checks
- Terraform initialization without remote backend access
- Terraform validation
- TFLint
- Checkov security scanning

Checkov is currently configured as a soft-fail security scan.

The CI validation workflow does not require AWS deployment credentials.

A separate GitHub OIDC bootstrap configuration provides the identity foundation for future authenticated deployment workflows. Deployment permissions must be explicitly configured and reviewed.

## HTTPS

HTTPS is optional.

When enabled, the ALB uses an ACM certificate and redirects HTTP requests to HTTPS.

Certificate validation and DNS configuration must be completed before HTTPS can be used successfully.

## Cost Considerations

This architecture can incur ongoing AWS charges, particularly for:

- Application Load Balancer
- NAT Gateway
- EC2 instances
- EBS volumes
- CloudWatch
- Public IPv4 addresses
- Data transfer

The shared NAT Gateway is a deliberate cost optimization for this infrastructure environment. It introduces a cross-AZ dependency and is not equivalent to a fully resilient per-AZ NAT design.

Review the AWS pricing for your region before deployment.

## Deployment and Validation

### AWS Deployment Verification

The initial infrastructure deployment was successfully provisioned and validated in AWS.

Verification included:

- EC2 instance health and status checks
- HTTP application accessibility
- AWS Systems Manager connectivity
- VPC networking and route table verification
- Security group rule validation
- S3 security and versioning configuration
- Successful Terraform resource destruction

Deployment evidence is available in the documentation directory.

### Infrastructure Upgrade Validation

The current architecture extends the original deployment with multi-AZ networking, an Application Load Balancer, Auto Scaling, monitoring and GitHub OIDC deployment policies.

Validation includes:

- Terraform formatting and configuration validation
- TFLint static analysis
- Checkov security scanning
- GitHub Actions CI pipeline verification

The upgraded architecture has not yet undergone end-to-end AWS runtime validation.

## Cleanup

Review the destruction plan before removing application infrastructure:

```powershell
terraform plan -destroy
```

Only after confirming the intended resources:

```powershell
terraform destroy
```

The remote state backend is managed separately and should be preserved unless explicitly decommissioning the project.

## Future Improvements

- Dynamic Auto Scaling policies
- Per-AZ NAT Gateways for higher availability
- Automated application deployment
- HTTPS and custom domain verification
- ALB access log integration
- Automated integration testing
- Disaster recovery testing
- Infrastructure drift detection
- Deployment workflow using GitHub OIDC

## Technologies

- AWS
- Terraform
- GitHub Actions
- Amazon EC2
- Application Load Balancer
- Auto Scaling
- CloudWatch
- SNS
- IAM
- S3
- AWS Systems Manager
- AWS Budgets
- TFLint
- Checkov



