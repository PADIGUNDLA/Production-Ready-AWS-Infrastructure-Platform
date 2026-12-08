# Production-Ready AWS Infrastructure Platform

Reusable Terraform for a two-AZ AWS web platform, alongside an optional private Kubernetes lab, a Go service, and local observability tooling. The repository is a learning and portfolio project; its production environment is an example configuration and has not been deployed or production-certified.

<p align="center">
  <a href="https://github.com/PADIGUNDLA/Production-Ready-AWS-Infrastructure-Platform/actions/workflows/terraform-validation.yml"><img alt="Terraform validation" src="https://github.com/PADIGUNDLA/Production-Ready-AWS-Infrastructure-Platform/actions/workflows/terraform-validation.yml/badge.svg?branch=main"></a>
  <img alt="Terraform" src="https://img.shields.io/badge/Terraform-1.10%2B-844FBA?logo=terraform&logoColor=white">
  <img alt="AWS" src="https://img.shields.io/badge/AWS-infrastructure-232F3E?logo=amazonaws&logoColor=white">
  <img alt="Go" src="https://img.shields.io/badge/Go-1.24-00ADD8?logo=go&logoColor=white">
  <img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-green.svg">
</p>

> **Status:** Terraform, Kubernetes, and application configurations are present in the repository. CI is configured for validation. No AWS deployment, image publication, or live cluster operation is claimed. Jenkins release and cluster deployment require a manual opt-in parameter.

## Table of contents

<details open>
<summary>Browse the project</summary>

- [Overview](#overview)
- [Key features](#key-features)
- [Architecture](#architecture)
- [AWS services](#aws-services-and-responsibilities)
- [Technology stack](#technology-stack)
- [Repository structure](#repository-structure)
- [Infrastructure workflow](#infrastructure-workflow)
- [CI/CD workflow](#cicd-workflow)
- [Terraform modules](#terraform-modules)
- [Security](#security)
- [Monitoring and logging](#monitoring-and-logging)
- [Prerequisites](#prerequisites)
- [Local setup](#local-setup)
- [AWS configuration](#aws-configuration)
- [Terraform commands](#terraform-commands)
- [Validation and testing](#validation-and-testing)
- [Deployment](#deployment)
- [Cleanup](#cleanup)
- [Cost considerations](#cost-considerations)
- [Screenshots and dashboards](#screenshots-and-dashboards)
- [Troubleshooting](#troubleshooting)
- [Learning outcomes](#learning-outcomes)
- [Future improvements](#future-improvements)
- [Interview questions](#interview-questions)
- [Author](#author)

</details>

---

## Overview

This repository keeps two distinct infrastructure examples together:

1. **AWS web platform** — `environments/dev` and `environments/prod` compose reusable Terraform modules for a VPC, public ALB, private EC2 Auto Scaling application tier, isolated PostgreSQL RDS, IAM/SSM, CloudWatch, and SNS. Route 53 and ACM HTTPS are optional inputs.
2. **Private Kubernetes lab** — `cloud-native/terraform` provisions networking and private EC2 nodes for a single-control-plane kubeadm lab. Ansible configures the nodes; Jenkins and Helm provide an optional application delivery path.

The Go dashboard and Compose observability stack can also run locally without AWS. The sample web platform does **not** connect its application to the provisioned RDS database.

## Key features

- Shared Terraform modules with separate dev and prod roots and S3 state backend examples using native lockfiles.
- Public and isolated subnet tiers across two Availability Zones; development can share one NAT Gateway, while production defaults to one per AZ.
- ALB-to-application and application-to-database security-group references; no public EC2 or database ingress.
- Encrypted EBS and RDS storage, IMDSv2, SSM instance profiles, and RDS-managed master credentials.
- Optional private kubeadm lab with Ansible, Helm, and namespace-scoped Jenkins deployment credentials.
- Go HTTP service with health/readiness routes, Prometheus metrics, JSON request logs, and lightweight OTLP/HTTP trace export.
- Local Prometheus, Grafana, Fluent Bit, Elasticsearch, Kibana, OpenTelemetry Collector, and Jaeger Compose stack.
- GitHub Actions validation and a Jenkins pipeline whose external release/deployment stage is manually enabled.

## Architecture

The diagram shows the two AWS tracks. The left side is the modular web platform; the right side is an optional, separate Kubernetes lab. The local Compose stack is independent of both.

```mermaid
flowchart TB
  subgraph web[Web platform: environments/dev or environments/prod]
    Internet((Internet)) --> ALB[Public Application Load Balancer]
    subgraph VPC1[VPC across two Availability Zones]
      ALB -->|HTTP 80| ASG[Private EC2 Auto Scaling group]
      ASG -->|PostgreSQL 5432, network rule only| RDS[(Private encrypted PostgreSQL RDS)]
      IGW[Internet Gateway] --> Public[Public subnets: ALB and NAT]
      Public --> NAT[NAT Gateway: one shared in dev, one per AZ by default in prod]
      NAT --> AppSubnets[Private application subnets]
      AppSubnets --> ASG
      DBSubnets[Isolated database subnets] --> RDS
    end
    ASG --> CW[CloudWatch dashboard and alarms]
    ALB --> CW
    RDS --> CW
    CW --> SNS[SNS email subscription, optional recipient]
    TF1[Terraform modules] -. provisions .-> VPC1
  end
  subgraph lab[Optional cloud-native lab: cloud-native/terraform]
    TF2[Terraform] --> LabVPC[Separate VPC: public and private subnets]
    LabVPC --> Nodes[Private management, Jenkins, control plane and worker EC2 nodes]
    Nodes --> SSM[Systems Manager access]
    Nodes --> Ansible[Ansible configuration]
    Ansible --> K8s[kubeadm cluster: one control plane]
    K8s --> Helm[Helm application and observability releases]
  end
  Local[Local Go app and Docker Compose] --> Telemetry[Prometheus, Grafana, logs, traces]
```

### Architecture explanation

| Track | Traffic and control path | Availability and boundary |
| --- | --- | --- |
| Web platform | Internet → ALB → EC2 Auto Scaling group; app-to-RDS is allowed by security-group reference | ALB, app, and database subnet placement spans two AZs. Dev defaults to one NAT and single-AZ RDS; prod defaults to NAT per AZ and Multi-AZ RDS. |
| Kubernetes lab | Terraform → private EC2 nodes → Ansible over SSM → kubeadm; Jenkins can deploy the Helm chart | Separate VPC and state. One control plane and local-path storage make this a lab, not a highly available cluster. |
| Local observability | Go app → Prometheus metrics, Fluent Bit logs, OTEL traces | Docker Compose binds published ports to localhost; no AWS account is required. |

The RDS instance is infrastructure-only in this example: the `application/` Nginx page does not consume its endpoint. Read [architecture details](docs/architecture.md) before proposing changes.

## AWS services and responsibilities

| Service | Responsibility in the configured web platform |
| --- | --- |
| VPC, subnets, route tables, IGW, NAT Gateway | Separate public, application, and isolated database network paths. |
| EC2, Launch Template, Auto Scaling | Run the sample web tier in private application subnets. |
| Application Load Balancer | Public HTTP listener; optional ACM-backed HTTPS listener and redirect. |
| RDS for PostgreSQL | Private encrypted database, backups, log exports, and RDS-managed master secret. |
| IAM and Systems Manager | Instance role limited to the managed-instance policy; administration without SSH ingress. |
| CloudWatch and SNS | Dashboard, CPU/ALB alarms, and optional email notifications. |
| S3 | Optional remote Terraform state and native `.tflock` state locking; bucket is provisioned separately. |
| Route 53 and ACM | Optional existing hosted zone alias and certificate; neither is created by default. |

The Kubernetes lab additionally uses EC2, IAM, VPC networking, NAT, and SSM; Kubernetes itself is installed with Ansible rather than an AWS-managed control plane.

## Technology stack

| Area | Tools |
| --- | --- |
| Infrastructure | AWS, Terraform, S3 remote state, TFLint, Checkov |
| Configuration and delivery | Ansible, Jenkins, GitHub Actions, Helm, Kubernetes/kubeadm |
| Application | Go 1.24, Docker, Docker Compose |
| Observability | CloudWatch, Prometheus, Grafana, Fluent Bit, Elasticsearch, Kibana, OpenTelemetry, Jaeger |
| Container security | Distroless non-root runtime, Trivy image scan in Jenkins |

## Repository structure

```text
.
├── .github/workflows/              # Terraform, app, Helm, Ansible and Compose validation
├── app/                            # Go service, tests and multi-stage Dockerfile
├── application/                    # Nginx sample page and EC2 user data
├── ansible/                        # SSM inventory and private lab configuration
├── cloud-native/terraform/         # Optional kubeadm lab infrastructure
├── cloud-native/kubernetes/        # Gateway and observability manifests
├── ci/jenkins/                     # Jenkins image, local compose and configuration
├── docs/                           # Architecture, deployment, cost, security and interview guide
├── environments/{dev,prod}/        # Independent web-platform Terraform roots
├── helm/devops-dashboard/          # App chart, service, probes, route and monitoring
├── modules/                        # Reusable AWS Terraform modules
├── observability/                  # Local Prometheus, Grafana, Fluent Bit and OTEL configs
├── scripts/                        # Validation, plan-only helper and safe cleanup guidance
├── tests/                          # Python network and security invariants
├── docker-compose.observability.yml
├── Jenkinsfile
└── README.md
```

| Project area | Entry point |
| --- | --- |
| Terraform environments | [dev](environments/dev/) · [prod](environments/prod/) |
| Reusable AWS modules | [modules/](modules/) |
| Optional private cluster lab | [cloud-native Terraform](cloud-native/terraform/) · [Ansible playbook](ansible/playbooks/site.yml) |
| Go application | [app/](app/) |
| Kubernetes delivery | [Helm chart](helm/devops-dashboard/) |
| CI workflows | [Terraform validation](.github/workflows/terraform-validation.yml) · [cloud-native validation](.github/workflows/cloud-native-validation.yml) |
| Operator documentation | [deployment](docs/deployment-guide.md) · [security](docs/security.md) · [costs](docs/cost-estimation.md) · [interview guide](docs/interview-guide.md) |

## Infrastructure workflow

1. Review environment defaults and the [cost guide](docs/cost-estimation.md).
2. Run local validation and inspect the Terraform modules.
3. Create an S3 state bucket separately, then prepare the environment-specific backend configuration.
4. Configure an AWS CLI SSO/profile identity and local `terraform.tfvars` from the example.
5. Use the plan-only helper and inspect the saved plan and caller identity.
6. Apply only after an independent review and explicit operator approval.

```mermaid
flowchart LR
  Code[Terraform change] --> Fmt[terraform fmt]
  Fmt --> Tests[Invariant tests]
  Tests --> Init[init with backend disabled]
  Init --> Validate[validate, TFLint and Checkov]
  Validate --> Backend[Operator prepares S3 backend]
  Backend --> Identity[Verify AWS identity and cost]
  Identity --> Plan[Create and review saved plan]
  Plan --> Approval{Explicit human approval}
  Approval -->|Approved outside CI| Apply[Manual apply]
  Approval -->|Not approved| Stop[Stop: no resources created]
```

## CI/CD workflow

GitHub Actions validates Terraform formatting, module invariants, Terraform roots, Go tests/build, Docker build, Helm rendering, Ansible syntax, and Compose configuration. It has read-only repository permissions and no AWS credentials or deployment step.

Jenkins checks out the repository, tests/builds the Go service, builds and scans a container. On `main`, registry publication and Helm deployment run only when `RELEASE_AND_DEPLOY` is selected for that build. Jenkins requires the configured Docker Hub credential, username, kubeconfig, and a reachable cluster. See the [deployment guide](docs/deployment-guide.md).

```mermaid
flowchart LR
  Push[Commit or pull request] --> GHA[GitHub Actions validation]
  GHA -->|Terraform| TF[fmt, invariant tests, init, validate, TFLint, Checkov]
  GHA -->|Application| Go[Go tests, vet, build and Docker build]
  GHA -->|Delivery configs| Other[Helm, Ansible syntax and Compose checks]
  Push --> Jenkins[Jenkins: Go checks, Docker build, Trivy scan]
  Jenkins --> Gate{main branch and RELEASE_AND_DEPLOY=true?}
  Gate -->|No| Done[Validation/build only]
  Gate -->|Yes| Publish[Push image to configured registry]
  Publish --> Helm[Helm upgrade to configured cluster]
```

## Terraform modules

The `modules/platform` composition wires the following focused modules: `vpc`, `security-groups`, `iam`, `ec2`, `autoscaling`, `alb`, `rds`, `cloudwatch`, `sns`, and optional `route53`. Dev and prod roots pass environment-specific sizing and availability settings. The separate cloud-native root is intentionally independent and does not reuse the web-platform network module.

Both web roots and the lab declare an S3 backend. The web roots enable S3 native lockfiles; backend bucket creation and security are operator responsibilities. Never commit state, `.tfplan` files, backend config, or real variable files.

## Security

- EC2 instances and RDS are private; the RDS security group permits PostgreSQL only from the application security group.
- ALB ingress defaults to the configured public CIDRs; app ingress is ALB security-group-only.
- EC2 uses an IAM instance profile for SSM, encrypted gp3 root storage, and required IMDSv2 tokens.
- RDS storage is encrypted, public access is disabled, backups are enabled, and the master password is managed by RDS in Secrets Manager.
- Terraform state should use a dedicated private, encrypted, versioned S3 bucket with narrow IAM access. State can contain sensitive values even when marked sensitive.
- CI uses repository read permissions and does not authenticate to AWS. Jenkins credentials belong in Jenkins Credentials, not source files.
- The local Jenkins Compose file mounts the Docker socket; use only in a trusted local sandbox.

Review [security notes](docs/security.md) and documented Checkov skips before adapting this project. The default domainless ALB serves HTTP; add an ACM certificate for HTTPS before exposing a real application.

## Monitoring and logging

| Signal | Implementation | What to inspect |
| --- | --- | --- |
| AWS infrastructure | CloudWatch dashboard and EC2 CPU, ALB 5xx, and RDS CPU alarms | Alarm state/reason, target health, ASG activity, and RDS events. |
| VPC traffic | Optional production-default VPC Flow Logs to CloudWatch Logs, 30-day retention | Query accepted/rejected flows by ENI, address, and port. Log ingestion/storage is billable. |
| Local metrics | App `/metrics` → Prometheus → Grafana | Prometheus targets and dashboard panels. Request duration is a cumulative sum, not a histogram/p95. |
| Local logs | JSON stdout → Fluent Bit → Elasticsearch → Kibana | Fluent Bit input/output health, Elasticsearch indices, and Kibana search. |
| Local traces | App OTLP/HTTP → Collector → Jaeger | Collector logs/receivers and Jaeger service traces. The exporter is a small demo implementation. |

## Prerequisites

- Terraform 1.10 or newer, AWS CLI, and an AWS identity configured through SSO or the standard credential chain for an approved deployment.
- Git and Python 3 for local infrastructure invariant tests.
- Optional checks: TFLint, Checkov, Go 1.24+, Helm, Docker Engine with Compose v2, and Ansible for the lab.
- AWS provider downloads and some checks require network access. The Terraform lockfiles pin provider selections for the web-platform roots.

## Local setup

Clone the repository, then run the Go service and tests from `app/`. To start local observability, create `.env` from `.env.example`, replace the local Grafana password, then:

```bash
docker compose -f docker-compose.observability.yml up -d --build
```

Local endpoints: app `http://localhost:8080`, Grafana `http://localhost:3000`, Prometheus `http://localhost:9090`, Jaeger `http://localhost:16686`, and Kibana `http://localhost:5601`. Published ports bind to loopback. The Compose stack is resource-intensive, especially Elasticsearch; stop it when finished.

## AWS configuration

For the web platform, copy `environments/dev/terraform.tfvars.example` to `terraform.tfvars` and `backend.hcl.example` to `backend.hcl` in the selected environment. Fill the dedicated existing state bucket and unique state key. Configure AWS CLI SSO/profile and verify `aws sts get-caller-identity`.

For the optional cluster lab, use `cloud-native/terraform/backend.hcl.example` and its variables. Its five private EC2 instances, NAT, and supporting resources can produce substantial charges. Review the [cost guide](docs/cost-estimation.md) and lab architecture before planning.

## Terraform commands

Local initialization and validation do not use a remote backend or create AWS resources:

```bash
terraform -chdir=environments/dev init -backend=false
terraform -chdir=environments/dev validate
terraform -chdir=environments/prod init -backend=false
terraform -chdir=environments/prod validate
terraform -chdir=cloud-native/terraform init -backend=false
terraform -chdir=cloud-native/terraform validate
```

The opt-in helper `bash scripts/deploy.sh dev` verifies a non-root AWS identity and saves a plan; it does **not** apply. Review [deployment guidance](docs/deployment-guide.md) for the backend setup and manually gated apply process.

## Validation and testing

```bash
terraform fmt -check -recursive .
python tests/test_infrastructure.py
terraform -chdir=environments/dev init -backend=false && terraform -chdir=environments/dev validate
terraform -chdir=environments/prod init -backend=false && terraform -chdir=environments/prod validate
terraform -chdir=cloud-native/terraform init -backend=false && terraform -chdir=cloud-native/terraform validate
cd app && go test ./... && go vet ./... && go build ./...
helm lint helm/devops-dashboard
helm template devops-dashboard helm/devops-dashboard --namespace devops-demo
```

Run `bash scripts/validate.sh` for the supported aggregate checks. Add `tflint` and `checkov` locally for those optional script stages; GitHub Actions configures them in CI. Docker, AWS deployment, remote Ansible execution, and live cluster behavior require their respective environments and are not implied by local validation.

## Deployment

No AWS deployment is automated by GitHub Actions. For the web platform, use the plan-only helper, review the saved plan and charges, and obtain explicit approval before a manual apply. For the Kubernetes lab, configure Ansible secrets and SSM prerequisites only after reviewing its separate Terraform plan. Jenkins cluster release is a separate manually enabled pipeline action and does not provision AWS infrastructure.

Follow [docs/deployment-guide.md](docs/deployment-guide.md) for the complete procedure. Never run `terraform apply` against an unreviewed plan.

## Cleanup

`bash scripts/cleanup.sh` is informational and never destroys resources. After an approved deployment, inspect a `terraform plan -destroy`, database backups/snapshots, deletion protection, state retention, and recurring charges. Destroy only through a separately approved operator action.

## Cost considerations

An always-on ALB, NAT Gateway(s), EC2 Auto Scaling instances, RDS, CloudWatch, and storage incur charges. Production defaults add a second NAT Gateway, Multi-AZ RDS, and VPC Flow Logs. The Kubernetes lab adds five EC2 instances, NAT, EBS, and traffic. Local Elasticsearch also has significant laptop memory/storage needs. No bill estimate is claimed; model the exact region and runtime in the [AWS Pricing Calculator](https://calculator.aws/) and read [docs/cost-estimation.md](docs/cost-estimation.md).

## Screenshots and dashboards

The repository includes an architecture illustration. It describes the intended tracks and is not evidence of a running deployment. To add a real dashboard image, run the local stack or an approved deployment, capture the Grafana dashboard without credentials or sensitive data, save it under `docs/images/`, and replace the placeholder below. Do not use mock or fabricated runtime images.

<p align="center"><img src="Screenshot%202026-12-07%20160457_edited.png" alt="Illustration of the web platform and optional private Kubernetes lab" width="620"></p>
<p align="center"><em>Illustrative architecture overview; no AWS deployment is implied.</em></p>

`[Dashboard screenshot placeholder — replace with a verified capture at docs/images/grafana-dashboard.png]`

The dashboard definition is [platform.json](observability/grafana/dashboards/platform.json); the AWS dashboard is defined in [modules/cloudwatch/main.tf](modules/cloudwatch/main.tf).

## Troubleshooting

| Symptom | First checks |
| --- | --- |
| Terraform init cannot reach registry | Check network access and retry provider initialization; `validate` needs providers installed. |
| Backend init fails | Confirm the S3 bucket exists, backend file/key/region are correct, and identity can access state and lockfile. |
| ALB targets unhealthy | Check EC2 cloud-init/Nginx, target path/port, NAT egress, and ALB/app security groups. |
| SSM cannot connect | Check instance profile, agent, DNS, and outbound HTTPS via NAT or endpoints. |
| RDS secret or connectivity question | The demo app does not connect to RDS; inspect private subnet group, SG reference, and Secrets Manager ARN. |
| No local metrics/logs/traces | Check `/metrics`, Prometheus targets, Fluent Bit output/Elasticsearch health, and OTEL Collector/Jaeger logs. |

See [docs/troubleshooting.md](docs/troubleshooting.md) for more detail.

## Learning outcomes

- Compose reusable Terraform modules into isolated dev and prod roots.
- Explain subnet routing, NAT tradeoffs, security-group references, SSM access, and remote state locking.
- Review an AWS plan for availability, blast radius, and cost before approval.
- Connect CI validation to container build/scanning and gated Helm delivery.
- Follow metrics, logs, and traces across a small service and local toolchain.
- Distinguish configuration and local validation from a verified cloud deployment.

## Future improvements

- Add application-to-database integration only with a defined secret-access and migration design.
- Add account-tested Terraform plans, policy checks, and module tests in a disposable AWS sandbox.
- Add ALB access logs with a reviewed bucket policy and lifecycle, plus TLS/domain inputs for real public use.
- Replace demo OTLP code with OpenTelemetry SDK instrumentation and histogram metrics.
- Add durable Kubernetes storage, control-plane resilience, secrets management, image signing, and a protected release approval flow if the lab scope expands.

## Interview questions

See [docs/interview-guide.md](docs/interview-guide.md) for 30 questions and answers tied to the code in this repository.

## Author

**Padigundla Ganesh** — Cloud and DevOps engineering, Infrastructure as Code, Kubernetes, automation, and observability.

- [GitHub](https://github.com/PADIGUNDLA)
- [LinkedIn](https://www.linkedin.com/in/padigundla-ganesh-aab241258)
- [MIT License](LICENSE)
