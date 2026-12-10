# Portfolio evidence

This folder contains genuine screenshots collected from the AWS console during the deployment verification. The application infrastructure was subsequently destroyed, so these images are historical snapshots and do not show resources that currently exist. The table maps the captured screenshots to the planned evidence and notes what is not visible; a screenshot should not be treated as proof of details it does not show.

Before sharing screenshots, review them for credentials, private keys, account identifiers, or other sensitive information and redact anything that should not be public.

## Evidence status

| Evidence item | Captured file(s) | Status and visible evidence |
|---|---|---|
| `nginx-website.png` | — | Not captured yet. |
| `ec2-status-checks.png` | [`ec2-status-checks.png`](./ec2-status-checks.png) | Historical. Shows the project instance running with 3/3 checks passed at capture time; the instance is now terminated. |
| `security-group-rules.png` | [`security-group-rules.png`](./security-group-rules.png) | Partial, historical. Shows the HTTPS, HTTP, and SSH ingress rule types and TCP protocol; source CIDRs and outbound rules are not visible. The application security group has since been destroyed. |
| `vpc-overview.png` | [`vpc-overview.png`](./vpc-overview.png) | Historical. Shows the project VPC selected and Available; the VPC CIDR is not visible. The VPC has since been destroyed. |
| `vpc-subnets.png` | [`vpc-subnets.png`](./vpc-subnets.png) | Partial, historical. Shows a subnet list with project public-subnet names; subnet CIDRs and Availability Zones are not visible. The VPC and subnets have since been destroyed. |
| `ssm-managed-instance.png` | — | Not captured yet. |
| `s3-security-settings.png` | [`s3-security-settings.png`](./s3-security-settings.png) | Partial, historical. Shows the application bucket, region, and versioning enabled; encryption, public-access block, and ownership settings are not visible. The application bucket has since been deleted. |

No Nginx website or SSM managed-instance screenshot was captured, although those checks passed during deployment verification. Capture new evidence only after a future deployment, and capture clearer screenshots for the missing details before treating the corresponding planned evidence as complete.
