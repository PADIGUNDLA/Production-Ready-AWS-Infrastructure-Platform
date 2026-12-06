# Production-Ready AWS Infrastructure Platform

Reusable Terraform for a three-tier AWS platform: a public Application Load Balancer, private Auto Scaling application instances, and an isolated PostgreSQL database. The repository includes separate development and production configurations, CI validation, operational scripts, and deployment guidance.

> **Deployment status:** This repository has not been deployed to AWS. CI validates code only; it has no AWS credentials or deployment steps. The deployment helper stops after creating a saved plan and never applies or destroys resources. A successful Terraform validation does not verify AWS account permissions, service quotas, regional capacity, resource conflicts, live costs, or runtime health. Complete the checks in [docs/deployment-guide.md](docs/deployment-guide.md) before requesting deployment approval.

## Readiness status

The repository is prepared for a reviewed deployment plan, but deployment readiness has **not** been fully verified. No AWS identity check, remote-backend initialization, plan, apply, or deployment was run for this review.

| Check | Result in this review |
| --- | --- |
| `terraform fmt -check -recursive .` | Passed |
| `terraform validate` for dev and prod | Passed using the existing local Terraform initialization |
| `terraform init -backend=false` | Local refresh blocked because this environment cannot reach `registry.terraform.io`; passed in GitHub Actions |
| `tests/test_infrastructure.py` | Not run locally because Python 3 is unavailable; passed in GitHub Actions |
| TFLint and Checkov | Not installed locally; both passed in GitHub Actions |
| GitHub Actions | Passed for [commit `f28eeee`](https://github.com/PADIGUNDLA/Production-Ready-AWS-Infrastructure-Platform/commit/f28eeee680c927c87d67096a6d196d6ab03d23f8), for both dev and prod |
| AWS preflight and saved plan | Not run; they require account-specific configuration and AWS access |

Run the full local validation script from Bash after installing Python 3, Terraform, and the optional static-analysis tools. A passing local or CI validation is a code check, not approval to deploy. CI runs on a push to `main`, but contains no `apply`, `destroy`, or AWS authentication step.

## Architecture

```mermaid
flowchart TB
    Internet((Internet)) --> ALB
    R53["Optional Route 53 alias"] -. optional .-> ALB
    subgraph VPC["VPC across two Availability Zones"]
        IGW["Internet Gateway"] --> PublicA["Public subnet AZ-a"]
        IGW --> PublicB["Public subnet AZ-b"]
        PublicA --> ALB["Public Application Load Balancer"]
        PublicB --> ALB
        ALB --> AppA["Private app subnet AZ-a"]
        ALB --> AppB["Private app subnet AZ-b"]
        AppA --> ASG["EC2 Auto Scaling Group"]
        AppB --> ASG
        AppA --> NAT["NAT gateway(s) for outbound app traffic"]
        AppB --> NAT
        AppA --> DB["Isolated database subnet(s)"]
        AppB --> DB
        DB["Encrypted, private RDS PostgreSQL"] --> Secret["RDS-managed Secrets Manager secret"]
    end
    ASG --> CW["CloudWatch alarms and dashboard"]
    DB --> CW
    CW --> SNS["SNS email notifications"]
```

Each environment uses two availability zones. Database subnets have no default internet route. The development environment shares one NAT gateway to reduce fixed costs; production defaults to one NAT gateway per AZ. Both choices are configurable.

## Technology and security

- Terraform modules for VPC, security groups, IAM, EC2 launch templates, Auto Scaling, ALB, RDS, CloudWatch, SNS, Route 53, and platform composition.
- Amazon Linux 2023 instances run in private subnets with IMDSv2 required, encrypted gp3 root volumes, and no SSH ingress.
- An EC2 instance profile uses Systems Manager for instance management; no access keys or SSH key pairs are configured.
- The ALB accepts public HTTP. Supply an existing ACM certificate ARN to enable HTTPS and redirect HTTP to HTTPS.
- The database is private, encrypted, backed up, and reachable only from the application security group. RDS generates and manages its master password in Secrets Manager.
- Production defaults enable database deletion protection, multi-AZ RDS, ALB deletion protection, two NAT gateways, 30-day VPC flow logs, and a final snapshot.
- State uses an existing S3 bucket and Terraform's S3 lockfile mechanism (`use_lockfile`); no DynamoDB lock table is required.

## Repository layout

```text
.
├── .github/workflows/terraform-validation.yml
├── application/                 # Sample page and Linux user-data template
├── docs/                         # Architecture, deployment, cost, troubleshooting
├── environments/
│   ├── dev/                      # Development state and defaults
│   └── prod/                     # Production state and hardened defaults
├── modules/
│   ├── alb/
│   ├── autoscaling/
│   ├── cloudwatch/
│   ├── ec2/
│   ├── iam/
│   ├── platform/                 # Reusable composition of the service modules
│   ├── rds/
│   ├── route53/
│   ├── security-groups/
│   ├── sns/
│   └── vpc/
└── scripts/
    ├── cleanup.sh
    ├── deploy.sh
    ├── install_dependencies.sh
    └── validate.sh
```

Every Terraform module has `main.tf`, `variables.tf`, `outputs.tf`, and a provider constraint. The AWS provider is constrained to the 6.x series; Terraform must be 1.10 or newer (for S3 lockfiles) and below 2.0.

## Delivery checklist

- [x] Phase 1: Local environment inspection and isolated repository initialization.
- [x] Phases 2-9: Terraform foundation, networking, security, compute, ALB, RDS, monitoring, and optional DNS.
- [x] Phase 10: GitHub Actions validation without AWS credentials or deployment.
- [x] Phase 11: Documentation and architecture diagram.
- [x] Phase 11 validation: Local Terraform formatting and validation passed; the full GitHub Actions checks, including Python invariants, fresh provider initialization, TFLint, and Checkov, passed for dev and prod.
- [ ] Phase 12: AWS identity/resource inspection, account-specific cost review, and saved plan. This remains gated on explicit approval; no AWS calls or plan have been made.

## Prerequisites

- Terraform >= 1.10, AWS CLI v2, Git, and Bash (Git Bash or WSL also works on Windows).
- AWS credentials configured locally through an AWS CLI profile, SSO, or the standard AWS credential chain. **Never send or commit access keys.**
- An existing, dedicated S3 bucket for Terraform state, with versioning, server-side encryption, and S3 Block Public Access enabled. Create and review this bucket separately; this project does not bootstrap it.
- Optional: TFLint and Checkov for local static analysis; GitHub Actions runs both.
- Optional: an ACM certificate in the same region for HTTPS, an existing public Route 53 hosted zone, and an email address for alarms.

The default region is `ap-south-1`. Change `aws_region` if your selected instance classes or services are unavailable in that region.

## Local setup and validation

From the project directory, create ignored local configuration copies (PowerShell):

```powershell
Copy-Item environments\dev\terraform.tfvars.example environments\dev\terraform.tfvars
Copy-Item environments\dev\backend.hcl.example environments\dev\backend.hcl
Copy-Item environments\prod\terraform.tfvars.example environments\prod\terraform.tfvars
Copy-Item environments\prod\backend.hcl.example environments\prod\backend.hcl
```

Set the S3 bucket name in each `backend.hcl`; configure only the environment you intend to use. Review and adjust each environment's `terraform.tfvars`. The checked-in `.example` files contain placeholders and are safe to commit.

Run local checks without contacting AWS or using the remote backend:

```bash
bash scripts/validate.sh
```

Equivalent Terraform commands for one environment:

```bash
terraform fmt -check -recursive .
terraform -chdir=environments/dev init -backend=false
terraform -chdir=environments/dev validate
```

The validation workflow downloads the pinned provider and modules from their registries. It does not configure AWS credentials or deploy infrastructure.

## Deployment preparation

**Do not run an apply until the AWS account, region, resource conflicts, saved plan, and estimated costs have been reviewed and deployment has been explicitly approved.** The helper intentionally stops at a saved plan:

```bash
bash scripts/deploy.sh dev
# or, after a separate production review:
bash scripts/deploy.sh prod
```

It asks for a typed confirmation, displays the active AWS identity, initializes the configured S3 backend, and writes an ignored `dev.tfplan` or `prod.tfplan`. It never runs `terraform apply` or `terraform destroy`. Review the deployment and account checks in the [deployment guide](docs/deployment-guide.md) before any manual apply.

## Monitoring and notifications

The configuration creates an EC2 Auto Scaling group CPU alarm, ALB 5xx alarm, RDS CPU alarm, and a CloudWatch dashboard. Set `alert_email` in the environment's local `terraform.tfvars`; the SNS subscription remains pending until its recipient confirms the AWS subscription email. See [deployment verification and monitoring](docs/deployment-guide.md#monitoring-and-notifications).

## Cost and security considerations

NAT gateways, ALB hours and LCU usage, EC2 uptime, RDS capacity and backups, CloudWatch alarms/logs, Secrets Manager, and data transfer can incur charges. Production's two NAT gateways and Multi-AZ RDS cost more than development's shared NAT and single-AZ database. Review the [cost guide](docs/cost-estimation.md) and AWS Pricing Calculator for your region, workload, and planned runtime before approving a plan.

No RDS password is supplied through Terraform variables or stored in this repository. Do not commit `terraform.tfvars`, backend configuration, state, saved plans, credentials, or secrets. Remote state contains sensitive infrastructure metadata and must be access-controlled.

## Troubleshooting

See the [troubleshooting guide](docs/troubleshooting.md) for backend initialization, provider validation, AWS identity, capacity, health check, and notification issues.

## Screenshots

No AWS deployment screenshots are included because this project has not been deployed or verified in an AWS account. Add genuine, redacted screenshots only after deployment and independent verification.

## Future improvements

- Add VPC endpoints to reduce NAT egress for AWS service traffic.
- Add application/database integration and secret retrieval with a resource-scoped IAM policy.
- Add AWS Backup policies, budgets, and organization-level guardrails.
- Add optional WAF, ACM certificate provisioning, and stricter production ingress controls.
- Add isolated module tests and policy-as-code checks as deployment requirements evolve.

## License

Licensed under the MIT License; see [LICENSE](LICENSE).
