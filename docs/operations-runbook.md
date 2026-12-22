# Operations Runbook

## Scope

These procedures describe operational checks for the upgraded architecture. They are not evidence of completed runtime or recovery testing.

## Application Health

1. Check the ALB listener and target group health.
2. Check ASG capacity and scaling activity.
3. Review EC2 status checks and instance logs.
4. Verify application responses through the ALB.

## Read-only Diagnostics

```powershell
aws autoscaling describe-auto-scaling-groups --region us-east-1
aws elbv2 describe-load-balancers --region us-east-1
aws logs describe-log-groups --region us-east-1
```

Confirm the AWS account and region before running diagnostics.

## Unhealthy Targets

Check target health reason codes, Nginx status, instance boot logs, security group rules and outbound connectivity.

## ASG Replacement

Review scaling activities and launch template configuration. Check quotas, subnet capacity and instance profile permissions before making changes.

## Logging

Review CloudWatch system, cloud-init and Nginx logs. VPC Flow Logs provide visibility into rejected network traffic.

## Monitoring

Review CloudWatch alarms and dashboards. Verify actual alarm actions and SNS subscriptions before relying on notifications.

## Cost Monitoring

Review AWS Budget notifications and current spending. Budgets are alerts, not hard spending limits.

## Recovery

Use the [backup and recovery guide](backup-and-recovery.md) for S3, Terraform state and infrastructure recovery procedures.

## Change Control

Review Terraform plans before applying changes. Do not modify remote state or destroy resources without explicit approval.
