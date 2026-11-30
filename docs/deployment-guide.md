# Deployment guide

## 1. Review the local project

Run `bash scripts/validate.sh` before initializing a remote backend. Terraform 1.10 or newer is required for native S3 lockfiles. The script performs Terraform formatting, initializes providers with `-backend=false`, and validates both environments. TFLint and Checkov run when installed locally and are always included in the GitHub Actions validation workflow.

## 2. Prepare the state bucket separately

Use an existing, dedicated S3 bucket in a supported region. Verify bucket versioning, server-side encryption, Block Public Access, and restricted IAM access. The backend uses native S3 lockfiles (`use_lockfile = true`); do not create a DynamoDB lock table for this configuration.

Copy the chosen environment's `backend.hcl.example` to its ignored `backend.hcl`, replace the bucket placeholder, and preserve its distinct `key`. Never store credentials or state configuration with secrets in source control. Backend initialization and state access can incur AWS requests and S3 charges.

## 3. Configure and verify the AWS identity

Copy `terraform.tfvars.example` to the ignored `terraform.tfvars`. Set the intended region and, if needed, an AWS CLI profile name. Configure AWS locally using AWS CLI SSO or another approved credential provider; never enter credentials in Terraform variables or chat.

Before creating resources, use read-only AWS CLI commands to confirm the caller identity and region, inspect existing resources in the selected region for naming/network conflicts, review service quotas, and confirm the account is the intended one. Do not proceed if ownership or resource conflicts are unclear.

## 4. Review expected charges and create a plan

Review [cost-estimation.md](cost-estimation.md), choose sizes and retention settings, then use the opt-in helper:

```bash
bash scripts/deploy.sh dev
```

The helper reads the optional `aws_profile` from local `terraform.tfvars` (or `AWS_PROFILE`), asks for confirmation, verifies the active identity, and refuses to plan as the account root principal. It initializes the S3 backend and saves a plan but does not apply changes. Review all planned additions, replacements, deletions, security groups, route tables, IAM, region, and backend before requesting deployment approval. The production environment additionally enables deletion protection and more highly available (and more expensive) NAT and RDS settings.

No apply is automated. Only after explicit approval and a second independent review should an operator manually apply the exact saved plan, for example:

```bash
terraform -chdir=environments/dev apply dev.tfplan
```

The approval, account inspection, and cost review are external gates; no AWS plan or deployment has been run as part of preparing this repository.

## 5. Verify deployment

After an approved manual apply:

1. Inspect Terraform outputs and confirm the ALB DNS name and expected environment.
2. Verify ALB listeners, target group health, and a successful response from the ALB DNS name.
3. Confirm EC2 instances have no public IP and run only in private app subnets. Use Systems Manager for authorized management.
4. Confirm the RDS instance reports `PubliclyAccessible = false`, encryption is enabled, backups are retained, and its subnet group contains the two isolated DB subnets.
5. Verify the DB security group allows TCP 5432 only from the application security group.
6. Confirm the RDS-managed secret exists in Secrets Manager and that access follows organizational policy.
7. Check the CloudWatch dashboard and alarm states. Alarms may remain insufficient-data until metrics arrive.
8. Confirm the SNS email subscription by using the confirmation message sent to its recipient.
9. If Route 53 is enabled, query the configured record and confirm it aliases to the ALB. DNS configuration is optional and requires an existing hosted zone.
10. Inspect CloudTrail and AWS billing/cost reports for the deployment window.

## Monitoring and notifications

CloudWatch dashboards include app-group CPU, ALB errors/latency, and RDS CPU. Alarm notifications publish to the environment SNS topic. Set `alert_email` before the approved deployment; the subscriber must confirm the email. Alarm and log retention/cost should be reviewed for the account.

## Optional GitHub Actions OIDC

The CI workflow intentionally has no AWS authentication and cannot deploy. If a separate, explicitly approved deployment workflow is added later:

- Configure the AWS IAM OIDC provider for `token.actions.githubusercontent.com`.
- Restrict the role trust policy to the exact repository and protected GitHub environment/branch subject; do not use a wildcard repository subject.
- Grant only environment-specific Terraform state access, lockfile permissions, and the exact infrastructure actions the role requires.
- Use `aws-actions/configure-aws-credentials` with GitHub OIDC; do not add static access keys.
- Keep plan review and environment approval as required gates. Never add automatic `apply` or `destroy` to pull-request workflows.

## Cleanup

`bash scripts/cleanup.sh` is informational only and never destroys infrastructure. Destruction requires explicit approval, inspection of a `terraform plan -destroy`, and a manually executed operation. Confirm RDS final snapshots, backups, deletion protection, retained state, and associated charges first.
