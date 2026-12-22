# AWS Infrastructure Architecture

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
