# AWS Terraform Learning Project

This modular AWS Terraform repository is a learning and portfolio project. It demonstrates reusable Terraform modules, remote-state bootstrapping, VPC networking, IAM, S3, EC2, CI validation, and static security scanning.

The Terraform configuration describes an intended AWS environment; **the main root infrastructure has not been deployed**. No runtime behavior is verified by this documentation. This is a learning project, not production-ready infrastructure.

The separate `backend-bootstrap` S3 bucket has already been provisioned for root remote state. This state-storage setup does not mean that the main/root application infrastructure has been deployed.

## Intended architecture

The root configuration calls separate network, compute, IAM, and storage modules. It defines a VPC in `us-east-1` with public and private subnets in two Availability Zones. The EC2 instance is configured in public subnet 1 with a public IPv4 address. A single NAT Gateway and Elastic IP can optionally provide outbound IPv4 connectivity to both private subnets; NAT is disabled by default.

```mermaid
flowchart LR
    developer["Developer<br/>Local PowerShell and Terraform"]
    ci["GitHub Actions<br/>Format, validate, TFLint, Checkov<br/>No AWS credentials or deployment"]
    root["Root Terraform configuration"]
    netModule["network module"]
    computeModule["compute module"]
    iamModule["IAM module"]
    storageModule["storage module"]

    developer -->|manual Terraform operations| root
    ci -.->|root checks only| root
    ci -.->|bootstrap checks only| bootstrapConfig
    root --> netModule
    root --> computeModule
    root --> iamModule
    root --> storageModule

    subgraph bootstrap["Separate backend-bootstrap configuration"]
        bootstrapConfig["Bootstrap Terraform"]
        bootstrapLocalState["Bootstrap state<br/>Local backend"]
        bootstrapConfig --> bootstrapLocalState
    end

    subgraph aws["Main/root application architecture — not deployed"]
        subgraph vpc["VPC 10.0.0.0/16 — us-east-1"]
            igw["Internet Gateway"]
            publicRouteTable["Public route table<br/>0.0.0.0/0 to IGW"]
            privateRouteTable["Shared private route table"]

            public1["Public subnet 1<br/>10.0.1.0/24<br/>us-east-1a"]
            public2["Public subnet 2<br/>10.0.2.0/24<br/>us-east-1b"]
            private1["Private subnet 1<br/>10.0.11.0/24<br/>us-east-1a"]
            private2["Private subnet 2<br/>10.0.12.0/24<br/>us-east-1b"]

            ec2["EC2<br/>Public IPv4"]
            ec2SecurityGroup["EC2 security group"]
            instanceProfile["EC2 instance profile"]
            iamRole["IAM role"]

            natEip["Optional NAT Elastic IP"]
            natGateway["Optional NAT Gateway<br/>in public subnet 1"]

            public1 -->|associated with| publicRouteTable
            public2 -->|associated with| publicRouteTable
            publicRouteTable -->|default route| igw
            igw --> internet["Internet"]

            private1 -->|associated with| privateRouteTable
            private2 -->|associated with| privateRouteTable
            public1 -->|hosts| ec2
            ec2SecurityGroup -->|attached to| ec2
            sshSource["Configured SSH CIDR"] -->|SSH| ec2SecurityGroup
            internet -->|HTTP and HTTPS| ec2SecurityGroup

            instanceProfile --> iamRole
            ec2 -->|uses| instanceProfile

            public1 -.->|when enabled| natGateway
            natEip --> natGateway
            privateRouteTable -.->|0.0.0.0/0 route only when enable_nat_gateway=true| natGateway
        end

        appBucket["Application S3 bucket"]
    end

    subgraph backendState["Separate backend state infrastructure — bucket already provisioned"]
        stateBucket["Remote-state S3 bucket<br/>Root state and native .tflock while locked"]
    end

    netModule --> vpc
    computeModule --> ec2
    iamModule --> iamRole
    storageModule --> appBucket
    bootstrapConfig -->|creates protected and versioned bucket| stateBucket
    root -.->|S3 backend state and native lockfile| stateBucket
```

With `enable_nat_gateway = false` (the default), the private route table has no internet egress route. VPC-local communication remains available through the VPC's local route. When enabled, the shared private route table receives a default route to the NAT Gateway in `us-east-1a`. This allows outbound connections from both private subnets; it does not make those subnets directly internet-reachable.

## Module responsibilities

| Module | Responsibility defined by Terraform |
|---|---|
| `network` | Creates the VPC, restricted default security group, Internet Gateway, two public and two private subnets, public/private route tables and associations, and optional single NAT Gateway, EIP, and private default route. |
| `compute` | Creates the EC2 security group and EC2 instance. SSH ingress uses the detected public IP as its CIDR; HTTP and HTTPS ingress are open to IPv4 internet traffic. The instance requires IMDSv2 and uses user data to install and start Nginx. |
| `iam` | Creates the EC2 role and instance profile, attaching `AmazonSSMManagedInstanceCore`. |
| `storage` | Creates the application S3 bucket with versioning, SSE-S3 encryption, public-access blocking, and bucket-owner-enforced ownership. |
| `backend-bootstrap` | Separately creates a randomly suffixed remote-state S3 bucket with versioning, SSE-S3, public-access blocking, ownership controls, `force_destroy = false`, and `prevent_destroy = true`. Its own state uses the local backend. |

The EC2 instance is configured in public subnet 1 and receives a public IPv4 address. Its security group permits HTTP and HTTPS from the internet; SSH is restricted to the configured SSH CIDR, currently derived from the public IP detected during Terraform evaluation.

## Prerequisites

- Terraform **1.15.8** is used by this project and CI. The Terraform configuration requires `>= 1.10.0`.
- AWS provider constraint: `~> 6.0`. The root also requires the HTTP provider (`~> 3.0`); the bootstrap configuration requires the Random provider (`~> 3.6`).
- AWS CLI and AWS credentials configured for the account where you intentionally choose to deploy. Terraform uses the AWS provider credential chain; do not commit credentials.
- Git.
- An SSH **public** key for the `public_key` input. Never supply or commit a private key.

The configured AWS region is `us-east-1`. Provider lockfiles are separate for the root and `backend-bootstrap`.

## Inputs

| Root variable | Required | Default | Description |
|---|---:|---|---|
| `public_key` | Yes | None | Public SSH key used to create the EC2 key pair. The variable is marked sensitive, but its value must be the public key, never a private key. |
| `enable_nat_gateway` | No | `false` | Enables one NAT Gateway, one EIP, and the private default route. Enabling NAT can incur ongoing charges. |

The network module also defines `vpc_cidr`, `project_name`, and `environment`, but these are not root inputs: the root module wiring supplies their values. The application bucket name is currently set directly in `storage-module.tf`, not exposed as a root variable.

## Remote state and setup

The root backend in `backend.tf` uses the S3 bucket `terraform-devops-state-2b6b96b290f32572`, key `devops-aws-terraform/terraform.tfstate`, region `us-east-1`, encryption, and Terraform's native S3 lockfile (`use_lockfile = true`). The bootstrap configuration is separate and has **no S3 backend block**, so its own Terraform state is local.

The bootstrap bucket name is generated by `random_id` and exposed as `state_bucket_name`. Before initializing the root backend, verify that this output exactly matches the literal bucket name in `backend.tf`. Do not change the root backend bucket casually.

### Bootstrap, if the bucket is not already managed

Run bootstrap initialization and validation independently. Review the plan before any bootstrap apply because bucket creation, retention, and storage have costs.

```powershell
Push-Location .\backend-bootstrap
terraform init -backend=false -input=false
terraform validate -no-color
terraform plan -input=false
# Only for first-time bootstrap, and only after reviewing the plan:
# terraform apply -input=false
# After the reviewed first-time apply:
# terraform output state_bucket_name
Pop-Location
```

Do **not** run bootstrap apply again as a routine setup step for a bucket already managed by this configuration. Use the existing bootstrap local state and its output to confirm the bucket. If the bucket exists but the local bootstrap state is missing or its ownership is uncertain, stop and reconcile that situation before applying anything. Preserve the bootstrap local state securely; do not commit it.

After confirming the bootstrap bucket matches `backend.tf`, initialize the root configuration with its configured S3 backend:

```powershell
terraform init -input=false
terraform validate -no-color
```

The following is an example of supplying the required public key locally in PowerShell. Use your actual public-key file path. The file shown is an example path already used by this project; do not substitute a private key.

```powershell
$env:TF_VAR_public_key = (Get-Content "$HOME\.ssh\devops-aws-project.pub" -Raw).Trim()
try {
    terraform plan -input=false
    # Apply only if you intentionally choose to deploy after reviewing the plan:
    # terraform apply -input=false
}
finally {
    Remove-Item Env:TF_VAR_public_key -ErrorAction SilentlyContinue
}
```

These are setup instructions, not a record that the commands were run. `enable_nat_gateway` remains false unless deliberately set, for example with `-var="enable_nat_gateway=true"`; enabling it creates a billable NAT Gateway.

## Outputs

The root configuration defines these outputs:

| Root output | Meaning |
|---|---|
| `vpc_id` | Project VPC ID |
| `ec2_instance_id` | Application EC2 instance ID |
| `app_public_ip` | Application EC2 public IPv4 address |
| `s3_bucket_name` | Application S3 bucket name |

Module outputs are also defined: network (`vpc_id`, `public_subnet_ids`, `private_subnet_ids`), compute (`security_group_id`, `instance_id`, `public_ip`), IAM (`instance_profile_name`, `iam_role_arn`), and storage (`bucket_name`, `bucket_arn`). The separate bootstrap outputs are `state_bucket_name`, `aws_region`, and `suggested_state_key`.

Root outputs are available only after the root infrastructure has been successfully applied and the root state contains those resources. The current root state has no deployed project resources, so this README does not report current output values.

## CI and security scanning

The GitHub Actions workflow runs for pushes and pull requests targeting `main` or `master`, with `contents: read` permission. It runs:

- Recursive Terraform formatting checks.
- Independent root and bootstrap `terraform init -backend=false` and validation steps.
- TFLint on root and bootstrap using TFLint `v0.66.0` and AWS ruleset `0.50.0`.
- Independent Checkov Terraform scans for root/local modules and `backend-bootstrap`, using Python `3.12` and Checkov `3.4.14`.

CI does not configure AWS credentials or OIDC, does not access the S3 backend, and does not run Terraform plan or apply. Checkov uses `--soft-fail`: findings are shown but do not by themselves fail the workflow. A green workflow therefore does **not** mean Checkov reported zero findings.

## Security design and limitations

- EC2 metadata options require IMDSv2 tokens.
- The VPC default security group is configured with no ingress or egress rules. The application EC2 uses its own security group.
- SSH is restricted to the configured CIDR derived from the current public IP; HTTP and HTTPS ingress are open to `0.0.0.0/0`.
- The EC2 security group allows all IPv4 egress.
- The application S3 bucket enables versioning, SSE-S3 (AES-256), public-access blocking, and bucket-owner-enforced ownership.
- The bootstrap state bucket enables versioning, SSE-S3, public-access blocking, and ownership controls. It also has `force_destroy = false` and a Terraform `prevent_destroy` lifecycle rule.
- The S3 buckets are not configured here with KMS encryption, access logging, lifecycle rules, cross-region replication, or event notifications. The VPC has no configured Flow Logs.
- This project has no load balancer or Auto Scaling Group; the EC2 instance is directly exposed through a public IPv4 address, with HTTP/HTTPS allowed from the internet.

These controls are learning examples, not a production security review or production-ready design.

## Cost considerations

Potential AWS charges include:

- EC2 compute and EBS storage.
- Public IPv4 addresses.
- S3 storage, requests, and retained object versions.
- If `enable_nat_gateway = true`, NAT Gateway hourly and per-GB data-processing charges.
- Potential cross-AZ data-transfer charges because both private subnets use one NAT Gateway in `us-east-1a`, including traffic from `us-east-1b`.

NAT is disabled by default to avoid its recurring hourly and processing charges. Check current AWS pricing for the selected region and expected traffic; no cost estimate is made here.

## Validation and testing status

These activities are distinct:

- **Terraform formatting and validation:** Local/static configuration checks; the workflow runs recursive formatting and validates root and bootstrap configurations after backend-disabled initialization.
- **TFLint:** Static Terraform linting for root and bootstrap with the configured AWS ruleset.
- **Checkov:** Static Terraform security-policy scanning. Its workflow steps use `--soft-fail`.
- **GitHub Actions:** Runs the checks above. It has no AWS credentials and does not deploy infrastructure.
- **Terraform plans:** Read-only plans can show proposed actions, but do not create resources or prove runtime behavior. Previously reviewed plans proposed resources to be created; they were not applied.

The main root infrastructure has **not** been deployed. There has been no runtime verification of EC2, Nginx, S3 operations, or actual network traffic. A successful plan, validation, lint, scan, or CI run does not prove deployment or runtime functionality.

## Cleanup and state protection

The root configuration manages application infrastructure using the S3 backend. The separate `backend-bootstrap` configuration manages the remote-state bucket using its own local state. Root cleanup does not ordinarily remove the separately managed backend bucket.

Before any future root destroy operation, review the plan carefully and preserve any data that must remain. The backend bucket must remain available while the root state and lockfile are stored there. The bootstrap bucket has `prevent_destroy` and `force_destroy = false`; do not remove it as part of routine root cleanup. Versioned S3 objects and delete markers may require separate, deliberate cleanup. Preserve the bootstrap local state and do not treat backend-bucket deletion as ordinary project cleanup.

## Project structure

```text
devops-aws-terraform/
├── .github/
│   └── workflows/
│       └── terraform-checks.yml
├── .gitignore
├── backend-bootstrap/
│   ├── .terraform.lock.hcl
│   ├── main.tf
│   ├── outputs.tf
│   └── versions.tf
├── modules/
│   ├── compute/
│   ├── iam/
│   ├── network/
│   └── storage/
├── .tflint.hcl
├── .terraform.lock.hcl
├── backend.tf
├── compute-module.tf
├── iam-module.tf
├── main.tf
├── moved.tf
├── network-module.tf
├── outputs.tf
├── providers.tf
├── storage-module.tf
├── variables.tf
└── README.md
```

## Future learning improvements

Not currently implemented:

- Add an Application Load Balancer and Auto Scaling Group.
- Move application compute into private subnets and design private access.
- Use one NAT Gateway per Availability Zone where the availability and cost tradeoff is justified.
- Add VPC endpoints for selected AWS services.
- Add appropriate observability, logging, and retention controls.
- Add a separately reviewed OIDC-based deployment workflow with least-privilege permissions.
