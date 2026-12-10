# AWS Terraform Learning Project

This modular AWS Terraform repository is a learning and portfolio project covering reusable modules, remote-state bootstrapping, VPC networking, IAM, S3, EC2, CI validation, and static security scanning.

The main/root infrastructure was deployed and verified in AWS on 11 December 2026, then successfully destroyed. **The application infrastructure is currently destroyed and is not running.** The separate S3 remote-state backend remains available. This is a learning project, not production-ready infrastructure.

The separate `backend-bootstrap` S3 bucket was provisioned for root remote state and remains in place. The application infrastructure is managed by the root configuration; the bootstrap configuration uses its own local state.

## Architecture and deployment lifecycle

The root configuration calls separate network, compute, IAM, and storage modules. The completed deployment used a VPC in `us-east-1` with two public and two private subnets across two Availability Zones. The Amazon Linux 2023 `t3.micro` EC2 instance ran Nginx in public subnet 1 with a public IPv4 address. Its 10 GB `gp3` root EBS volume was encrypted, and IMDSv2 was required. NAT was intentionally disabled to avoid its additional charges. The application resources shown in the diagram have since been destroyed; the diagram describes the former deployment, not the current AWS environment.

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

    subgraph aws["Former main/root application infrastructure — destroyed after verification"]
        subgraph vpc["Application VPC 10.0.0.0/16 — us-east-1 (destroyed)"]
            igw["Internet Gateway"]
            publicRouteTable["Public route table<br/>0.0.0.0/0 to IGW"]
            privateRouteTable["Shared private route table"]

            public1["Public subnet 1<br/>10.0.1.0/24<br/>us-east-1a"]
            public2["Public subnet 2<br/>10.0.2.0/24<br/>us-east-1b"]
            private1["Private subnet 1<br/>10.0.11.0/24<br/>us-east-1a"]
            private2["Private subnet 2<br/>10.0.12.0/24<br/>us-east-1b"]

            ec2["Previously deployed Amazon Linux 2023 EC2 t3.micro<br/>Nginx; public IPv4<br/>Encrypted 10 GB gp3 root volume; IMDSv2 required"]
            ec2SecurityGroup["EC2 security group"]
            instanceProfile["EC2 instance profile"]
            iamRole["IAM role"]

            natEip["Optional NAT Elastic IP<br/>not created; NAT disabled"]
            natGateway["Optional NAT Gateway<br/>not created; NAT disabled"]

            public1 -->|associated with| publicRouteTable
            public2 -->|associated with| publicRouteTable
            publicRouteTable -->|default route| igw
            igw --> internet["Internet"]

            private1 -->|associated with| privateRouteTable
            private2 -->|associated with| privateRouteTable
            public1 -->|hosts| ec2
            ec2SecurityGroup -->|attached to| ec2
            sshSource["Configured SSH CIDR"] -->|SSH| ec2SecurityGroup
            internet -->|HTTP and HTTPS ingress rules; no HTTPS listener/certificate| ec2SecurityGroup

            instanceProfile --> iamRole
            ec2 -->|uses| instanceProfile

            public1 -.->|when enabled| natGateway
            natEip --> natGateway
            privateRouteTable -.->|0.0.0.0/0 route only when enable_nat_gateway=true| natGateway
        end

        appBucket["Application S3 bucket<br/>destroyed"]
    end

    subgraph backendState["Persistent remote-state backend — remains after application destroy"]
        stateBucket["S3 backend bucket and root state object<br/>SSE-S3 AES256; native lockfile is temporary"]
    end

    netModule --> vpc
    computeModule --> ec2
    iamModule --> iamRole
    storageModule --> appBucket
    bootstrapConfig -->|separately provisioned; local bootstrap state| stateBucket
    root -.->|S3 backend state and native lockfile| stateBucket
```

The Terraform configuration has `enable_nat_gateway = false`. During the deployment, the private subnets had no internet egress route, while VPC-local communication remained available through the VPC's local route. Enabling the option would create one NAT Gateway in `us-east-1a` and a default route for the shared private route table; NAT was not created. The application VPC and its subnets have since been destroyed.

During the deployment, the EC2 security group allowed HTTP (TCP 80) and HTTPS (TCP 443) ingress from the internet and restricted SSH (TCP 22) to one configured public IPv4 address (`/32`). **Only the HTTP website was verified. An HTTPS/TLS listener and certificate were not configured or verified; the port 443 security-group rule does not mean HTTPS is working. The application security group was destroyed with the application infrastructure.**

## Module responsibilities

| Module | Responsibility defined by Terraform |
|---|---|
| `network` | Creates the VPC, restricted default security group, Internet Gateway, two public and two private subnets, public/private route tables and associations, and optional single NAT Gateway, EIP, and private default route. |
| `compute` | Creates the EC2 security group and EC2 instance. SSH ingress uses the detected public IP as its `/32` CIDR; HTTP and HTTPS ingress rules allow IPv4 internet traffic. The instance requires IMDSv2 and uses user data to install and start Nginx. The HTTPS ingress rule is not an HTTPS listener or TLS certificate. |
| `iam` | Creates the EC2 role and instance profile, attaching `AmazonSSMManagedInstanceCore`. |
| `storage` | Creates the application S3 bucket with versioning, SSE-S3 encryption, public-access blocking, and bucket-owner-enforced ownership. |
| `backend-bootstrap` | Separately creates a randomly suffixed remote-state S3 bucket with versioning, SSE-S3, public-access blocking, ownership controls, `force_destroy = false`, and `prevent_destroy = true`. Its own state uses the local backend. |

During the deployment, the EC2 instance was in public subnet 1 with a public IPv4 address. Its IAM role had `AmazonSSMManagedInstanceCore` attached and was associated with an instance profile; Systems Manager connectivity and read-only diagnostics were verified. These application resources have since been destroyed.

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

The root backend in `backend.tf` uses the S3 bucket `terraform-devops-state-2b6b96b290f32572`, key `devops-aws-terraform/terraform.tfstate`, region `us-east-1`, encryption, and Terraform's native S3 lockfile (`use_lockfile = true`). The backend bucket and state object still exist; the object uses AES256 server-side encryption. The lockfile is temporary and is not expected to persist when no Terraform operation is running. The bootstrap configuration is separate and has **no S3 backend block**, so its own Terraform state is local.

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

These are setup instructions for a deployment. The documented deployment currently has `enable_nat_gateway = false`; setting it to `true` would create a billable NAT Gateway and change private-subnet routing.

## Outputs

The root configuration defines these outputs:

| Root output | Meaning |
|---|---|
| `vpc_id` | Project VPC ID |
| `ec2_instance_id` | Application EC2 instance ID |
| `app_public_ip` | Application EC2 public IPv4 address |
| `s3_bucket_name` | Application S3 bucket name |

Module outputs are also defined: network (`vpc_id`, `public_subnet_ids`, `private_subnet_ids`), compute (`security_group_id`, `instance_id`, `public_ip`), IAM (`instance_profile_name`, `iam_role_arn`), and storage (`bucket_name`, `bucket_arn`). The separate bootstrap outputs are `state_bucket_name`, `aws_region`, and `suggested_state_key`.

Root outputs are available after the root infrastructure has been successfully applied and the state contains those resources. The application infrastructure is currently destroyed, so this README does not report live application output values.

## CI and security scanning

The GitHub Actions workflow runs for pushes and pull requests targeting `main` or `master`, with `contents: read` permission. It runs:

- Recursive Terraform formatting checks.
- Independent root and bootstrap `terraform init -backend=false` and validation steps.
- TFLint on root and bootstrap using TFLint `v0.66.0` and AWS ruleset `0.50.0`.
- Independent Checkov Terraform scans for root/local modules and `backend-bootstrap`, using Python `3.12` and Checkov `3.4.14`.

CI does not configure AWS credentials or OIDC, does not access the S3 backend, and does not run Terraform plan or apply. Checkov uses `--soft-fail`: findings are shown but do not by themselves fail the workflow. A green workflow therefore does **not** mean Checkov reported zero findings.

## Security design and limitations

The following describes the Terraform configuration and controls observed during the completed deployment. The application resources were subsequently destroyed, so these are not active AWS security settings.

- EC2 metadata options require IMDSv2 tokens.
- The VPC default security group is configured with no ingress or egress rules. The application EC2 uses its own security group.
- During deployment, SSH was restricted to the configured CIDR derived from the detected public IP; HTTP and HTTPS ingress rules allowed `0.0.0.0/0`.
- The EC2 security group allows all IPv4 egress.
- The application S3 bucket enables versioning, SSE-S3 (AES-256), public-access blocking, and bucket-owner-enforced ownership.
- The bootstrap state bucket enables versioning, SSE-S3, public-access blocking, and ownership controls. It also has `force_destroy = false` and a Terraform `prevent_destroy` lifecycle rule.
- The application S3 bucket and application VPC were destroyed. In the deployed configuration, the application bucket used SSE-S3, not KMS, and did not configure access logging, lifecycle rules, cross-region replication, or event notifications. The VPC did not configure Flow Logs.
- This project has no load balancer or Auto Scaling Group; the EC2 instance is directly exposed through a public IPv4 address, with HTTP/HTTPS allowed from the internet.

These controls are learning examples, not a production security review or production-ready design.

## Cost considerations

Potential AWS charges include:

- EC2 compute and EBS storage.
- Public IPv4 addresses.
- S3 storage, requests, and retained object versions.
- If `enable_nat_gateway = true`, NAT Gateway hourly and per-GB data-processing charges.
- Potential cross-AZ data-transfer charges because both private subnets use one NAT Gateway in `us-east-1a`, including traffic from `us-east-1b`.

NAT is disabled in this configuration to avoid its recurring hourly and processing charges. The application infrastructure has been destroyed, but the persistent backend bucket and its stored/versioned state may continue to incur S3 charges. Check current AWS pricing for the selected region and expected usage; no cost estimate or hard spending cap is claimed here.

## Validation and testing status

The infrastructure was deployed and verified on **11 December 2026**. Terraform apply reported **29 added, 0 changed, 0 destroyed**. The following eight verification areas passed at that time:

- **EC2 health and configuration:** Instance was running; system, instance, and attached EBS status checks passed. IMDSv2 was required.
- **EBS:** The 10 GB `gp3` root volume was encrypted and attached.
- **Security group:** SSH was restricted to one configured IPv4 `/32`; HTTP/HTTPS ingress rules and the outbound rule were inspected.
- **VPC and networking:** VPC CIDR, all four subnet CIDRs/AZs, Internet Gateway attachment, route-table associations, and routes were inspected. No NAT Gateway or private NAT route was present.
- **Application S3 bucket:** Versioning, SSE-S3 (`AES256`), all four public-access block settings, and `BucketOwnerEnforced` ownership were verified.
- **Systems Manager and Nginx:** The instance was Online in Systems Manager. Read-only Run Command confirmed Nginx was active and returned the expected page.
- **Terraform remote state:** The configured S3 state object was present; its contents were not downloaded for this verification.
- **Public HTTP endpoint:** The website returned HTTP 200 and the expected welcome page.

The Nginx checks returned:

```text
systemctl is-active nginx: active
curl -s http://localhost/:
<h1>DevOps AWS Project</h1><p>EC2 successfully deployed with Terraform 🚀</p>
Public HTTP response: 200
```

These deployment checks are separate from CI's static checks:

- **Terraform formatting and validation:** The workflow runs recursive formatting and validates root and bootstrap configurations after backend-disabled initialization.
- **TFLint:** Static Terraform linting for root and bootstrap with the configured AWS ruleset.
- **Checkov:** Static Terraform security-policy scanning. Its workflow steps use `--soft-fail`.
- **GitHub Actions:** Runs the checks above. It has no AWS credentials and does not deploy infrastructure.
- **Terraform plans:** Read-only plans show proposed actions; a plan alone does not prove deployment or runtime behavior.

The deployment was subsequently removed using the reviewed Terraform destroy plan. Terraform reported **0 added, 0 changed, 29 destroyed**. Read-only cleanup verification confirmed `terraform state list` returned no resource addresses, the EC2 instance was terminated, the application VPC and application S3 bucket were not found, and the separate remote-state backend bucket and encrypted state object remained. The application infrastructure is **currently destroyed and not running**. These results document a learning/portfolio lifecycle, not production readiness. HTTPS/TLS was not configured or verified.

## Evidence

The screenshots in [`docs/evidence/`](./docs/evidence/) are historical captures from the deployed environment; they do not show currently running application infrastructure. The evidence inventory describes what each screenshot does and does not show: [`docs/evidence/README.md`](./docs/evidence/README.md).

- [EC2 status checks](./docs/evidence/ec2-status-checks.png)
- [Security group rules](./docs/evidence/security-group-rules.png)
- [VPC overview](./docs/evidence/vpc-overview.png)
- [VPC subnets](./docs/evidence/vpc-subnets.png)
- [S3 security settings](./docs/evidence/s3-security-settings.png)

## Cleanup and state protection

The application resources managed by the root configuration have been destroyed. The separate `backend-bootstrap` configuration manages the persistent remote-state bucket using its own local state; the bucket and root state object remain after the application destroy.

The completed root destroy removed the application infrastructure without removing the backend bucket. Before any future deployment cleanup, review the destroy plan carefully and preserve any data that must remain. The backend bucket must remain available while root state is stored there. The bootstrap bucket has `prevent_destroy` and `force_destroy = false`; do not remove it as part of routine application cleanup. Versioned S3 objects and delete markers may require separate, deliberate cleanup. Preserve the bootstrap local state and do not treat backend-bucket deletion as ordinary project cleanup.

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
├── docs/
│   └── evidence/
│       ├── ec2-status-checks.png
│       ├── README.md
│       ├── s3-security-settings.png
│       ├── security-group-rules.png
│       ├── vpc-overview.png
│       └── vpc-subnets.png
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
