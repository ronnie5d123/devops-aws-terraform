# AWS Infrastructure Architecture

## Overview

The platform uses modular Terraform to define a multi-AZ AWS application architecture. The upgraded configuration has passed static validation and CI checks but has not been deployed end-to-end in AWS.

## Networking

- Custom VPC spanning two Availability Zones.
- Two public and two private subnets.
- Internet-facing Application Load Balancer.
- Private EC2 instances without public IP addresses.
- Shared NAT Gateway for outbound connectivity, enabled by default.
- S3 Gateway VPC Endpoint.
- VPC Flow Logs for network visibility.

## Compute

- Amazon Linux 2023 instances managed through a launch template.
- Auto Scaling Group with minimum 2, desired 2 and maximum 4 instances by default.
- Nginx application server and CloudWatch Agent.
- IMDSv2 enforcement and encrypted EBS volumes.
- ELB-based health checks.

## Load Balancing

The ALB forwards requests to healthy application targets. HTTPS is disabled by default and requires ACM certificate validation when enabled.

## Traffic Flow

1. Internet clients connect to the public ALB.
2. The ALB forwards requests to healthy private EC2 instances.
3. Private instances use the shared NAT Gateway for outbound internet access.
4. S3 traffic can use the S3 Gateway endpoint.

## Architecture Diagram

```mermaid
flowchart TD
    Client --> ALB
    ALB --> EC2_A
    ALB --> EC2_B
    EC2_A --> NAT
    EC2_B --> NAT
    NAT --> IGW
    EC2_A --> S3Endpoint
    EC2_B --> S3Endpoint
    S3Endpoint --> S3
    EC2_A --> CloudWatch
    EC2_B --> CloudWatch
```

## Availability Trade-offs

A shared NAT Gateway reduces fixed costs compared with one NAT Gateway per AZ, but introduces a shared outbound dependency and potential cross-AZ transfer charges.

## State and IAM

Terraform state and privileged IAM resources are managed through separate bootstrap configurations. The application root discovers existing IAM resources through data sources.

## Validation

The original infrastructure was deployed, verified and destroyed. The upgraded architecture has undergone static validation and CI checks. Runtime validation remains pending.

See [deployment evidence](evidence/README.md) and [backup and recovery](backup-and-recovery.md).
