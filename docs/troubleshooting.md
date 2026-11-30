# Troubleshooting

## `terraform init` cannot find the S3 backend

Confirm that the target state bucket already exists, that the selected profile has access to it, and that the environment's local `backend.hcl` contains the correct bucket, region, and unique state key. The local validation flow deliberately uses `terraform init -backend=false`.

S3 lockfile backends require Terraform 1.10 or later; this project requires Terraform 1.10+ for both local validation and the configured backend. Do not add a DynamoDB table to work around an outdated Terraform CLI.

## AWS provider authentication fails

Check `aws sts get-caller-identity` with the intended profile and confirm the region. Use AWS CLI SSO or the normal credential chain. Do not place access keys in `.tfvars`, backend files, GitHub variables, or source.

## `terraform validate` reports an unknown argument or provider constraint

Check `terraform version` (1.10 or newer), then run `terraform init -backend=false` in the environment directory so the lockfile and AWS provider are current. Commit generated `.terraform.lock.hcl` files to pin provider selections; do not commit `.terraform/`.

## ALB targets are unhealthy

Check EC2 user-data/cloud-init logs, the nginx service, the target group health-check path and port, and the ALB-to-app security-group rule. Verify the Auto Scaling group deployed into private application subnets and the public ALB spans two public subnets. Package installation requires outbound internet via NAT.

## Instances cannot reach Systems Manager

Confirm the instance profile is attached and the SSM agent is running. Verify application-subnet routes reach a NAT gateway and that DNS resolution and outbound HTTPS are available. For production, consider Systems Manager VPC interface endpoints instead of NAT access.

## RDS connection or secret issues

The sample web application does not implement database connectivity. Confirm the RDS subnet group, private DNS resolution, database port, and app-only security-group ingress. RDS creates and manages the master secret; its ARN is an output, not its password. Do not expose or log the secret value.

## Missing alarm email

SNS email delivery remains pending until the recipient confirms the subscription. Check spam/quarantine and the SNS subscription status in the selected account and region.

## Cost or quota error

Review the region's EC2/RDS availability and service quotas. NAT gateways, ALB LCUs, EC2/RDS uptime, snapshots, CloudWatch, and network transfer incur charges. Recheck the plan and calculator estimates before changing sizes or increasing quotas.
