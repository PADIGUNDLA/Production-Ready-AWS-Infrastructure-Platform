# Security notes

This is a portfolio reference configuration, not a completed production security assessment. Validate AWS account policies, network paths, operating-system lifecycle, application behavior, and compliance needs before deployment.

## Implemented controls

- The web platform places EC2 application instances in private subnets and RDS in isolated subnets with no default internet route.
- The ALB security group is the only source allowed to reach application port 80. The RDS security group accepts PostgreSQL only from the application security group.
- EC2 instances use an instance profile with `AmazonSSMManagedInstanceCore`; there is no SSH ingress rule or key-pair variable in the web-platform modules.
- Launch-template metadata requires IMDSv2, and gp3 root volumes are encrypted. RDS storage is encrypted, publicly inaccessible, and has automated backups.
- RDS manages its master password in Secrets Manager. Terraform exports the secret ARN, not the secret value.
- The default security group is emptied. CI has read-only GitHub contents permission and does not configure AWS credentials.
- App container uses a multi-stage build and a non-root Distroless runtime. Jenkins runs a Trivy scan before optional release.

## Review before use

- The web-platform ALB defaults to HTTP when no existing ACM certificate is supplied. The application security group allows public listener CIDRs by default; restrict `public_ingress_cidrs` where appropriate. Use TLS before serving sensitive traffic.
- Application egress allows HTTPS to `0.0.0.0/0` through NAT for package updates and SSM. Consider VPC endpoints and explicit egress destinations where they meet operational requirements.
- The web service does not use the RDS database. Do not infer that its role can read the RDS-managed secret; no secret-read policy is attached.
- A single shared development NAT reduces fixed gateway count but introduces an AZ dependency. Production defaults to one NAT per AZ at greater cost.
- The optional Kubernetes lab creates a Jenkins service account with the namespace `admin` ClusterRole. It is namespace-scoped but broad within that namespace; tighten RBAC if the chart scope is known.
- The local Jenkins Compose configuration mounts the host Docker socket, which gives the controller substantial host access. Keep it on a trusted, disposable machine.
- Local Elasticsearch security is disabled and its ports bind to loopback. Do not expose this Compose stack to an untrusted network.
- Checkov skips in Terraform are inline and explain cost, context, or optional-service tradeoffs. Re-evaluate each skip when changing the architecture; do not copy skips without reviewing the finding.

## State and credentials

Terraform state may contain sensitive infrastructure values. Use a dedicated S3 bucket with Block Public Access, server-side encryption, versioning, restricted IAM, and an approved retention/lifecycle policy. The S3 backend uses native lockfiles (`use_lockfile = true`) and needs Terraform 1.10 or newer. The state bucket is intentionally created outside these roots to avoid a bootstrap cycle.

Use AWS CLI SSO or an approved credential chain. Store Jenkins registry credentials in Jenkins Credentials. Keep `.env`, `terraform.tfvars`, `backend.hcl`, kubeconfigs, state, plans, and credentials out of Git. Rotate credentials if they are ever exposed.

## Security checks

GitHub Actions runs Checkov against Terraform and TFLint against configured roots. Jenkins scans the built app image for HIGH and CRITICAL vulnerabilities and fails on findings. Local checks depend on those tools being installed; a clean static scan does not prove runtime security or account policy compliance.
