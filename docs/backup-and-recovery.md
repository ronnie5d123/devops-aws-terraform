# Backup and Recovery Strategy

## Scope and current status

This guide describes recovery procedures for the architecture represented by
the current Terraform configuration. It is not evidence that the infrastructure
is currently deployed. The portfolio evidence documentation records that the
previous application infrastructure was destroyed; verify the AWS environment
before beginning any recovery.

The design uses private, replaceable EC2 instances in an Auto Scaling group
(ASG), an internet-facing Application Load Balancer (ALB), an application S3
bucket, and Terraform remote state in a separate S3 bucket. The application
stack spans two Availability Zones and intentionally uses one shared NAT
Gateway. Terraform state and the application bucket are separate data stores
with different recovery procedures.

## Recovery objectives

The following are proposed design objectives, not measured or guaranteed SLAs.
They assume access to the correct AWS account, working credentials, available
AWS services and quotas, a reviewed Terraform configuration, and an operator
available to perform the recovery. No recovery drill has validated these
targets. RPO (recovery point objective) describes the acceptable data-loss
window; RTO (recovery time objective) describes the target time to restore
service.

| Recovery case | Proposed RPO | Proposed RTO |
|---|---|---|
| EC2 instance or unhealthy target | Not applicable to instance-local data; instances are designed to be stateless | 30–60 minutes |
| Application S3 object overwrite or deletion | Recover the latest prior version that still exists; versioning does not guarantee a time-based RPO | 4 hours |
| Terraform remote-state corruption | The latest verified, usable S3 object version before the incident | 4 hours |
| Recreate application infrastructure | Not applicable to stateless compute; restore separately retained S3 data as needed | 4 hours |

Actual recovery time depends on diagnosis, account access, AWS service health,
DNS/ACM configuration, quotas, and operator review. Treat the targets as
planning goals and revise them after recovery exercises.

## What is and is not backed up

- **EC2 instances are stateless by design.** The launch template recreates
  Amazon Linux 2023 instances, installs Nginx, rsyslog, and the CloudWatch
  Agent, and configures the services through user data. The ASG replaces
  instances; local root-volume contents are not a backup. The encrypted gp3
  root volume has no configured snapshot schedule.
- **The ALB, target group, VPC, subnets, routes, security groups, NAT Gateway,
  endpoint, IAM resources, log groups, alarms, dashboard, and budget** are
  represented as Terraform-managed configuration and are recreated from the
  reviewed configuration. Their live settings are not backed up as independent
  configuration snapshots by this project.
- **Application data in S3 is persistent data.** The application bucket has
  versioning, SSE-S3 (AES256) default encryption, all four S3 Block Public
  Access settings enabled, `BucketOwnerEnforced` ownership, and a bucket
  policy denying requests that do not use HTTPS. Its lifecycle rule aborts
  incomplete multipart uploads after 7 days, expires noncurrent object
  versions after 90 days, and cleans up expired delete markers. Terraform also
  has `prevent_destroy` on the bucket resource. That guard does not prevent
  object deletion, deletion of object versions, or actions outside Terraform.
- **Terraform remote state** is stored in a separate S3 bucket configured with
  versioning, SSE-S3 encryption, public access blocking, ownership enforcement,
  and `prevent_destroy`; the root backend uses S3 native lockfile support.
  Versioning provides recoverable object versions in this bucket but is not
  cross-region or cross-account replication.
- **CloudWatch logs are retained, not backed up by this project.** The EC2 and
  VPC Flow Logs groups have 30-day retention. Flow Logs capture rejected
  traffic only. CloudWatch alarms and the dashboard provide visibility; the
  alarms have SNS notification actions configured. Email subscriptions must be confirmed before notifications can be received. The AWS Budget
  sends email notifications at its configured thresholds.

S3 versioning in the same account and region is not disaster recovery against
loss of that account or region. A sufficiently privileged identity can delete
object versions or change bucket controls. There is no configured cross-region
replication, cross-account copy, S3 Object Lock, or separate backup account.
The 90-day noncurrent-version lifecycle also means an older version may no
longer be recoverable after it expires.

## Recovery procedures

### 1. Failed EC2 instance or ASG replacement

1. Confirm the affected account and region (`us-east-1`) and inspect the ASG
   activity history, EC2 status checks, and target health in the target group.
   Use the AWS console or read-only commands such as:

   ```powershell
   aws autoscaling describe-scaling-activities --auto-scaling-group-name "<asg-name>" --region us-east-1
   aws elbv2 describe-target-health --target-group-arn "<target-group-arn>" --region us-east-1
   ```

2. Check CloudWatch Agent log groups for `/var/log/messages`,
   `/var/log/cloud-init-output.log`, and Nginx access/error logs. Check
   `cloud-init-output.log` for package installation or user-data failures.
   Use Systems Manager Session Manager where the instance is managed; do not
   open SSH ingress as a recovery shortcut.
3. If an instance is unhealthy, first verify the ASG health-check and grace
   period behavior and review recent scaling activity. The ASG is configured
   to replace unhealthy instances. Allow the replacement to launch from the
   launch template and verify it becomes healthy in the target group before
   considering the incident resolved.
4. If replacement does not occur, investigate ASG desired/minimum capacity,
   subnet IP capacity, EC2 quotas, launch-template version, IAM instance
   profile, package-repository connectivity, NAT Gateway health, and target
   group health-check results. Make only an approved, scoped change; do not
   manually recreate an instance outside the ASG as a substitute for fixing
   its launch path.

There is no instance data restore step: local instance data is considered
ephemeral. Any business-critical data must be stored in the application bucket
or another separately designed persistent service.

### 2. Failed or unhealthy ALB targets

1. Check target health reason codes, the ALB listener, target group port and
   `/` health-check response, and EC2/ASG status. Confirm Nginx is installed
   and running and that the EC2 security group allows HTTP only from the ALB
   security group.
2. Review the EC2 and Nginx CloudWatch log groups and ASG activity history.
   Distinguish an application/boot failure from an ALB, security-group,
   subnet, or capacity issue.
3. Allow the ASG to replace an instance that fails its configured health
   checks. If multiple targets fail, check shared dependencies—especially the
   single NAT Gateway, which is an intentional availability trade-off and
   potential single point of failure for outbound package and log delivery.
4. Confirm targets return to healthy and the ALB serves the expected response.
   The CloudWatch alarms and dashboard can aid diagnosis, but the alarms do
   not page an operator in this configuration.

If HTTPS is enabled, verify that the ACM certificate is issued and that the
required DNS validation record is present before restoring HTTPS listener
traffic. The Terraform design gates HTTPS and defaults it off; do not assume
that a certificate or DNS record currently exists.

### 3. Accidental application S3 object deletion or modification

1. Stop or correct the writer that caused the incident so it does not continue
   overwriting or deleting objects. Confirm the bucket and exact object key.
2. List versions for only the affected key. Substitute the bucket and key
   locally; do not list object contents broadly:

   ```powershell
   aws s3api list-object-versions `
     --bucket "<application-bucket>" `
     --prefix "<exact-object-key>" `
     --region us-east-1 `
     --query "Versions[].{Key:Key,VersionId:VersionId,IsLatest:IsLatest,LastModified:LastModified}" `
     --output table
   ```

   Review the returned key, version IDs, and timestamps; use only the exact
   requested key to select the correct prior version. List delete markers
   separately for that exact key:

   ```powershell
   aws s3api list-object-versions `
     --bucket "<application-bucket>" `
     --prefix "<exact-object-key>" `
     --region us-east-1 `
     --query "DeleteMarkers[?Key=='<exact-object-key>'].{Key:Key,VersionId:VersionId,IsLatest:IsLatest,LastModified:LastModified}" `
     --output table
   ```

   An entry under `Versions` is an object version that contains object data;
   an entry under `DeleteMarkers` is a deletion marker and contains no object
   data. If a delete marker is the latest entry, it hides earlier object
   versions from ordinary reads. Use the `Key` and `VersionId` to distinguish
   the marker from a recoverable data version; retrieve an actual prior entry
   from `Versions`, not the marker.
3. Retrieve the selected version to a restricted local location, not the
   repository, and validate it without printing sensitive contents:

   ```powershell
   aws s3api get-object `
     --bucket "<application-bucket>" `
     --key "<exact-object-key>" `
     --version-id "<selected-version-id>" `
     "<secure-local-file>" `
     --region us-east-1
   ```

4. After confirming the version is correct and obtaining the appropriate
   approval, restore it as a new current version of the same key. This
   preserves the existing current version in version history:

   ```powershell
   aws s3 cp "<secure-local-file>" "s3://<application-bucket>/<exact-object-key>" --region us-east-1
   ```

   Verify the restored object with the application owner. Protect and then
   securely remove the local recovery copy according to data-handling policy.
   Do not permanently delete versions as part of routine recovery.

This works only while the needed prior version remains available and the
operator has the required S3 permissions. Noncurrent versions are configured
to expire after 90 days; versioning is not a substitute for a separate backup.

### 4. Terraform remote-state corruption or accidental modification

Terraform state is sensitive operational data: never paste it into tickets,
chat, terminal transcripts, or source control. Stop all local and CI Terraform
writers first. Do not remove an active `.tflock` object manually; identify and
coordinate with the lock owner. Preserve the current object version and record
the candidate S3 version IDs before recovery.

1. Read the backend bucket, key, and region from the reviewed `backend.tf`.
   Confirm the bucket is the separate state bucket, not the application
   bucket. List versions for the exact state key, without retrieving or
   printing state contents:

   ```powershell
   aws s3api list-object-versions `
     --bucket "<backend-bucket>" `
     --prefix "<state-key-from-backend.tf>" `
     --region us-east-1 `
     --query "Versions[].{Key:Key,VersionId:VersionId,IsLatest:IsLatest,LastModified:LastModified}" `
     --output table
   ```

2. Choose a candidate known to predate the incident and download that exact
   S3 object version to a restricted local directory outside the repository.
   Confirm the returned `Key` is exactly the state key, not a similarly
   prefixed object or lockfile. Keep the S3 `VersionId` distinct from
   Terraform's numeric `serial`:

   ```powershell
   aws s3api get-object `
     --bucket "<backend-bucket>" `
     --key "<state-key-from-backend.tf>" `
     --version-id "<candidate-s3-version-id>" `
     "<secure-local-path>\candidate.tfstate" `
     --region us-east-1
   ```

3. Inspect only the candidate's Terraform state `version`, `serial`, and
   `lineage`; do not display the full JSON. For example, in PowerShell:

   ```powershell
   $candidate = Get-Content "<secure-local-path>\candidate.tfstate" -Raw | ConvertFrom-Json
   [pscustomobject]@{
     Version = $candidate.version
     Serial  = $candidate.serial
     Lineage = $candidate.lineage
   }
   ```

   Compare the lineage with the known-good state lineage and verify the serial
   against the incident timeline and any preserved state metadata. A matching
   lineage alone does not prove a candidate is correct; a larger serial alone
   does not prove its contents are correct. Confirm the candidate represents
   the intended infrastructure before restoring it.
4. Have a second operator review the selected S3 version, lineage, serial,
   state key, and recovery impact. Preserve the current state version so the
   recovery can be reversed. Use Terraform's normal state safeguards; never
   use `terraform state push -force` or blindly overwrite the backend object.
   If normal safeguards reject an older serial or a lineage mismatch, stop
   and escalate rather than bypassing the rejection. Any approved S3 version
   restoration must be a controlled change with all writers stopped and the
   pre-recovery version preserved. Restoring an older S3 version makes that
   object the current backend state object and is a sensitive write operation.
   Unlike Terraform's normal state push, a direct S3 version restoration
   bypasses Terraform's lineage and serial safeguards; S3 does not validate
   those state fields. Require explicit recovery approval and use the team's
   separately reviewed backend recovery procedure. If no such procedure
   exists, stop and establish one before changing the backend.
5. After an approved recovery, verify state metadata and resource addresses
   without exposing attributes, then review a fresh Terraform plan against
   actual AWS resources. Do not apply until discrepancies are understood and
   the plan has been reviewed. Remove secured local state copies when they are
   no longer required.

The backend bucket's versioning can recover prior state objects, but does not
prove which version is correct and does not protect against loss of the AWS
account or region. State recovery should be followed by configuration and
infrastructure reconciliation—not an automatic apply.

### 5. Recreate application infrastructure with Terraform

1. Confirm the target account, `us-east-1`, branch, reviewed Terraform
   configuration, required input variables, and remote-state access. The
   state bucket is a prerequisite and must not be recreated as part of the
   application stack.
2. Confirm whether the state is empty, valid, or recoverable. Do not create a
   new state lineage or replace existing state just to make a run succeed.
   If state is missing or inconsistent, follow the state-recovery procedure
   first.
3. Initialize the already configured backend without migrating state. Review
   the proposed changes using a Terraform plan and have an operator approve
   the exact resources before applying. Protect plan files and state files as
   sensitive artifacts; do not commit them.
4. Recreate the VPC, two-AZ subnets, routes, shared NAT Gateway, S3 Gateway
   endpoint, security groups, IAM, log groups, Flow Logs, ALB, target group,
   launch template, ASG, monitoring, and budget from Terraform. Check quotas,
   subnet address capacity, AMI availability, and outbound connectivity.
5. Verify the ASG instances register healthy, the application responds
   through the ALB, CloudWatch logs arrive, and expected monitoring resources
   exist. Verify the application bucket and its data separately; do not
   replace or empty it as part of stack recovery.
6. If HTTPS is enabled, complete ACM DNS validation before relying on the
   HTTPS listener. The DNS validation record is a manual prerequisite in this
   design.

The application S3 bucket's Terraform `prevent_destroy` is an additional
guard, not a backup. If a reviewed plan proposes destroying or replacing the
bucket, stop and investigate rather than removing the protection to force
recreation. The single shared NAT Gateway is intentional but reduces
availability if its AZ or the gateway fails; recovery may require restoring
that gateway before private instances can download packages or deliver logs.

## Recovery testing still required

Before treating this strategy as operational, run controlled exercises in an
approved environment:

- Verify ASG replacement and ALB health-check recovery after a test instance
  failure.
- Restore a non-sensitive test object from a prior S3 version, including a
  delete-marker case, and confirm lifecycle behavior near the 90-day boundary.
- Recover a test Terraform state object version in an isolated workflow;
  validate lineage/serial safeguards and lock handling without overwriting
  production state.
- Recreate the stack from the intended backend and confirm manual ACM/DNS
  prerequisites, private package access, CloudWatch delivery, and actual
  elapsed recovery time.
- Review who can delete S3 object versions or change versioning/lifecycle
  controls, and decide whether separate-account or cross-region backups are
  required for the desired disaster-recovery posture.
