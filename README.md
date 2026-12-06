# 🚀 Cloud-Native DevOps Platform on AWS

**Infrastructure as Code · CI/CD · Kubernetes · Observability**

A learning and portfolio platform that brings together reusable AWS infrastructure, a small Go web service, Docker, Kubernetes, Helm, Jenkins, and an observability stack. The repository has two distinct infrastructure tracks: the original modular AWS web-platform Terraform environments (`environments/dev` and `environments/prod`), and an optional five-node private kubeadm lab (`cloud-native/terraform`) with Ansible configuration.

> **Deployment status:** No AWS resources are created by CI. The Kubernetes lab has not been deployed or validated against a live AWS account. Local checks are listed below; an AWS plan, cost review, account/permissions check, and operator review are still required before any deployment. Do not run `terraform apply` unless you have reviewed and approved the exact plan.

## 📑 Table of Contents

- [Project Overview](#-project-overview)
- [Project Highlights](#-project-highlights)
- [Why This Project](#-why-this-project)
- [Architecture](#-architecture)
- [CI/CD Workflow](#-cicd-workflow)
- [Technology Stack](#-technology-stack)
- [Repository Structure](#-repository-structure)
- [Infrastructure Overview](#-infrastructure-overview)
- [Kubernetes and Helm](#-kubernetes-and-helm)
- [Jenkins Pipeline](#-jenkins-pipeline)
- [Monitoring, Logging, and Tracing](#-monitoring-logging-and-tracing)
- [Local Observability](#-local-observability)
- [Validation](#-validation)
- [AWS Lab Preparation](#-aws-lab-preparation)
- [Troubleshooting](#-troubleshooting)
- [Limitations and Future Improvements](#-limitations-and-future-improvements)
- [Author](#-author)
- [License](#-license)

## 📦 Repository

- **GitHub:** [PADIGUNDLA/Production-Ready-AWS-Infrastructure-Platform](https://github.com/PADIGUNDLA/Production-Ready-AWS-Infrastructure-Platform)
- **Container image:** `docker.io/PADIGUNDLA/devops-dashboard` (published only by the configured Jenkins pipeline)

## 📊 Project Summary

| Category | Implementation |
| --- | --- |
| Cloud | AWS (Terraform environments and optional private EC2 lab) |
| Infrastructure as Code | Terraform modules and environment roots |
| Configuration management | Ansible over AWS Systems Manager Session Manager |
| CI/CD | Jenkins Pipeline; GitHub Actions for validation only |
| Application | Go HTTP dashboard, health endpoints, Prometheus metrics, JSON logs, OTLP traces |
| Containers | Docker; local Docker Compose observability stack |
| Orchestration | Kubernetes using kubeadm in the optional lab |
| Packaging and routing | Helm, Gateway API, NGINX Gateway Fabric |
| Metrics | Prometheus and Grafana |
| Logs | Fluent Bit, Elasticsearch, Kibana |
| Traces | OpenTelemetry Collector and Jaeger |
| Image scanning | Trivy |

## 📖 Project Overview

The project demonstrates how infrastructure provisioning, application delivery, container orchestration, and telemetry can fit together in a reproducible workflow. The Go service exposes `/healthz`, `/readyz`, and `/metrics`; it emits structured request logs and can export traces using OTLP/HTTP. A Helm chart packages the service for Kubernetes and includes a ServiceMonitor and Gateway API HTTPRoute.

For local evaluation, Docker Compose starts the application and observability services without AWS. For the AWS lab, Terraform provisions private EC2 nodes and networking; Ansible installs Kubernetes, Jenkins, Gateway API, and observability components. These are separate from the existing `dev` and `prod` Terraform roots, which provision a modular ALB/Auto Scaling/RDS platform.

## 🚀 Project Highlights

- Reusable Terraform modules and separate development/production environments.
- Optional private AWS kubeadm lab with one management node, one Jenkins node, one control plane, and two workers.
- SSM-based administration; the lab nodes have no public IP or SSH ingress.
- Go service with tests, health/readiness probes, Prometheus exposition, JSON logs, and OTLP trace export.
- Jenkins pipeline builds and scans a Docker image, then can publish and deploy from `main` when credentials and a Kubernetes cluster are configured.
- Helm deployment with resource requests, security context, health probes, optional HPA, ServiceMonitor, and Gateway API route.
- Local Docker Compose stack for Prometheus, Grafana, Fluent Bit, Elasticsearch, Kibana, OpenTelemetry Collector, and Jaeger.
- GitHub Actions validates code and infrastructure; it does not authenticate to AWS or deploy.

## 🎯 Why This Project

Learning tools in isolation does not show how they work together. This repository is a practical reference for Infrastructure as Code, configuration management, CI, container builds, Kubernetes delivery, metrics, centralized logs, and distributed traces. It is a demonstration environment and still needs account-specific capacity, security, resilience, backup, and operational review before production use.

## 🏗 Architecture

```mermaid
flowchart LR
    Dev[Developer] --> Git[GitHub]
    Git --> CI[GitHub Actions validation]
    Git --> Jenkins[Jenkins Pipeline]
    Jenkins --> Build[Go test and Docker build]
    Build --> Scan[Trivy scan]
    Scan --> Registry[Docker Hub]
    Scan --> Helm[Helm upgrade]
    Helm --> K8s[Kubernetes on private EC2]
    User[User] --> Gateway[NGINX Gateway Fabric]
    Gateway --> App[Go dashboard]
    App --> Prom[Prometheus]
    Prom --> Grafana[Grafana]
    App --> OTel[OpenTelemetry Collector]
    OTel --> Jaeger[Jaeger]
    App --> Fluent[Fluent Bit on nodes]
    Fluent --> ES[Elasticsearch]
    ES --> Kibana[Kibana]
    TF[Terraform] --> AWS[AWS VPC and EC2]
    AWS --> Ansible[Ansible via SSM]
    Ansible --> K8s
```

### Request and telemetry paths

- Requests enter through a Gateway API listener and route to the Kubernetes Service and Go pod.
- Prometheus scrapes the application metrics endpoint through a ServiceMonitor.
- Fluent Bit collects container logs from cluster nodes and forwards them to Elasticsearch for Kibana search.
- The app exports OTLP/HTTP traces to the Collector, which sends them to Jaeger.
- In the local stack, services bind to localhost; they are not exposed to the public network.

## 🔁 CI/CD Workflow

The Jenkinsfile defines checkout, Go tests/vet/build, Docker build, Trivy scan, and optional publish/deploy stages. Publish and deployment stages run only on the `main` branch and require Jenkins credentials and a reachable Kubernetes API. The Jenkins job must be configured to poll SCM or receive a webhook; the supplied Jenkins installation is private and does not open a public webhook endpoint.

GitHub Actions runs validation on pull requests and pushes to `main`. It does not build-and-push a release image, access AWS credentials, run Terraform apply, or deploy workloads.

## 🛠 Technology Stack

| Area | Technologies |
| --- | --- |
| AWS | VPC, EC2, IAM instance profiles, SSM, NAT Gateway, Security Groups |
| IaC and config | Terraform, Ansible |
| CI/CD | Jenkins, GitHub Actions |
| Application | Go |
| Containers | Docker, Docker Compose |
| Kubernetes | kubeadm, containerd, Flannel |
| Delivery and routing | Helm, Gateway API, NGINX Gateway Fabric |
| Observability | Prometheus, Grafana, Fluent Bit, Elasticsearch, Kibana, OpenTelemetry, Jaeger |
| Security | Trivy, encrypted EBS, IMDSv2, non-root application container |

## 📂 Repository Structure

```text
.
├── .github/workflows/             # CI validation; no cloud deployment
├── app/                           # Go service, tests, and Dockerfile
├── ansible/                       # SSM dynamic inventory and host/cluster setup
├── cloud-native/terraform/        # Optional private Kubernetes-lab infrastructure
├── cloud-native/kubernetes/       # Gateway and observability manifests
├── ci/jenkins/                    # Jenkins image, plugins, local compose, CasC
├── docs/                          # Existing AWS platform guides and cost notes
├── environments/dev/              # Existing development AWS platform root
├── environments/prod/              # Existing production AWS platform root
├── helm/devops-dashboard/          # Application Helm chart
├── modules/                       # Reusable Terraform modules
├── observability/                  # Local Prometheus, Fluent Bit, OTEL, Grafana
├── scripts/                        # Existing validation and operator helpers
├── tests/                          # Infrastructure invariant tests
├── docker-compose.observability.yml
├── Jenkinsfile
└── README.md
```

## ☁️ Infrastructure Overview

### Existing Terraform environments

`environments/dev` and `environments/prod` use the modules under `modules/` to define the original AWS web-platform architecture: VPC, ALB, Auto Scaling application instances, RDS, monitoring, and supporting services. Their state backends are S3; create the bucket separately and configure the ignored `backend.hcl` files from the examples in each environment.

### Optional cloud-native lab

`cloud-native/terraform` is a separate, opt-in root. It provisions two public and two private subnets, one NAT Gateway by default, and five private EC2 instances: management, Jenkins, control plane, and two workers. Instances use encrypted gp3 root volumes, IMDSv2, and SSM. The cluster has a single control plane and is intended for a controlled demonstration, not high availability.

The lab uses an S3 backend with native lockfiles. Prepare a dedicated state bucket and copy `cloud-native/terraform/backend.hcl.example` to the ignored `backend.hcl` before backend initialization. Terraform apply has not been run for this lab.

## ☸️ Kubernetes and Helm

The Ansible playbook configures kubeadm with containerd and Flannel, installs the Gateway API CRDs and NGINX Gateway Fabric, and deploys observability services. The application chart is under `helm/devops-dashboard` and includes a Deployment, Service, ServiceAccount, optional HPA and ServiceMonitor, and HTTPRoute.

The cluster uses the local-path provisioner for a single-node Elasticsearch PVC. Local-path data is tied to its node and is not a backup or highly available storage solution. No ingress-nginx controller is included: that community controller was retired in March 2026 and no longer receives security updates. This repo uses NGINX Gateway Fabric with Gateway API instead. See the [Kubernetes announcement](https://kubernetes.io/blog/2026/01/29/ingress-nginx-statement/) and [NGINX Gateway Fabric Helm installation guide](https://docs.f5.com/nginx-gateway-fabric/1.5.0/installation/installing-ngf/helm/).

## ⚙️ Jenkins Pipeline

The root `Jenkinsfile` uses credential ID `dockerhub-credentials` for Docker Hub. Configure the Jenkins controller with a kubeconfig that can manage only the `devops-demo` namespace, then configure a Pipeline job pointing to this repository. Jenkins deploys the chart only for `main`; the release name and namespace are `devops-dashboard` and `devops-demo`.

The local Jenkins Compose file is optional. It mounts the Docker socket and is suitable only for a trusted local sandbox. Set `DOCKER_GID`, credentials, and the kubeconfig mount before starting it. Never commit `.env`, passwords, tokens, kubeconfigs, or Terraform state.

## 📊 Monitoring, Logging, and Tracing

| Signal | Path | Purpose |
| --- | --- | --- |
| Metrics | Go `/metrics` → Prometheus → Grafana | Request count, in-flight requests, cumulative latency |
| Logs | Container stdout → Fluent Bit → Elasticsearch → Kibana | Structured request log search |
| Traces | Go OTLP/HTTP → OTel Collector → Jaeger | Inspect sampled request spans |

The Go service uses a lightweight hand-written Prometheus exposition and OTLP/HTTP exporter to keep its module dependency-free. It is not a full OpenTelemetry SDK integration. The request duration metric is a cumulative sum; it does not provide histogram buckets or a true p95 quantile. Dashboards should not label the sum as p95 latency.

## 🖥 Local Observability

Prerequisites: Docker Engine with Compose v2. Copy `.env.example` to `.env`, replace the Grafana password with a strong local value, then start the stack from the repository root:

```bash
docker compose -f docker-compose.observability.yml up -d --build
```

| Component | Local URL |
| --- | --- |
| Go application | http://localhost:8080 |
| Grafana dashboard | http://localhost:3000/d/devops-platform-live/devops-platform-live-monitoring?orgId=1&refresh=5s |
| Prometheus | http://localhost:9090 |
| Jaeger | http://localhost:16686 |
| Kibana | http://localhost:5601 |

The demo traffic service makes periodic health requests for visible metrics. Stop only that generator with `docker compose -f docker-compose.observability.yml stop demo-traffic`. Stop the stack with `docker compose -f docker-compose.observability.yml down`. On Linux, Elasticsearch may require `vm.max_map_count=262144` on the Docker host.

## ✅ Validation

Checks performed while preparing this repository:

- Go unit tests and `go vet` passed previously; rerun them locally with a writable cache as shown below.
- Helm lint/template and the existing Terraform environment checks were performed before the cloud-native additions; run the full commands below after changes.
- Docker, AWS, and remote Ansible execution are not available as verified runtime checks here.
- No AWS resources were deployed, and no image was published.

Run local checks:

```bash
cd app
go test ./...
go vet ./...
go build ./...
cd ..
helm lint helm/devops-dashboard
helm template devops-dashboard helm/devops-dashboard --namespace devops-demo
terraform fmt -check -recursive .
python tests/test_infrastructure.py
```

Terraform validation for an environment (provider download/network access required):

```bash
terraform -chdir=environments/dev init -backend=false
terraform -chdir=environments/dev validate
terraform -chdir=environments/prod init -backend=false
terraform -chdir=environments/prod validate
terraform -chdir=cloud-native/terraform init -backend=false
terraform -chdir=cloud-native/terraform validate
```

These commands validate configuration; they do not confirm live AWS permissions, quotas, capacity, costs, or runtime health.

## 🧭 AWS Lab Preparation

Before provisioning, review [architecture](docs/architecture.md), [cost estimates](docs/cost-estimation.md), and [deployment guidance](docs/deployment-guide.md). The cluster lab can incur substantial hourly EC2, NAT Gateway, EBS, data transfer, and S3 charges. Use a dedicated account or sandbox, confirm the AWS identity and region, inspect quotas, and create the backend bucket separately.

```bash
Copy-Item cloud-native/terraform/backend.hcl.example cloud-native/terraform/backend.hcl
terraform -chdir=cloud-native/terraform init -backend-config=backend.hcl
terraform -chdir=cloud-native/terraform plan -out=cluster.tfplan
```

Review the full saved plan and expected costs. Then configure Ansible dependencies and SSM inventory (`ANSIBLE_SSM_BUCKET`, `AWS_REGION`) plus secrets in the controller environment. `GRAFANA_ADMIN_PASSWORD` and `JENKINS_ADMIN_PASSWORD` must each be at least 24 characters; `DOCKERHUB_USERNAME` is required. Keep secrets outside tracked files. Apply and Ansible execution require a separate operator decision and are not run by this CI workflow.

## 🛠 Troubleshooting

| Issue | Checks |
| --- | --- |
| Go cache access denied | Set `GOCACHE` to a writable folder inside the workspace, for example `$env:GOCACHE="$PWD/.go-cache"` in PowerShell. |
| Compose Elasticsearch exits | On Linux, set host `vm.max_map_count` to `262144`, then restart the service. |
| Grafana login fails | Confirm `.env` values and recreate the local container after changing credentials. |
| No Prometheus metrics | Check `/metrics`, Prometheus targets, ServiceMonitor labels, and chart values. |
| No logs in Kibana | Check Fluent Bit logs and Elasticsearch health/index creation. |
| No traces in Jaeger | Confirm app OTLP endpoint, Collector receiver/exporter, and Jaeger health. |
| Kubernetes nodes are NotReady | Check containerd, kubelet, Flannel, node security-group traffic, and SSM connectivity. |
| Ansible cannot discover hosts | Confirm Terraform tags, AWS credentials, required collections, `AWS_REGION`, and an existing SSM session bucket. |
| Jenkins cannot deploy | Verify Docker Hub credential ID, Jenkins kubeconfig/context, namespace permissions, and chart values. |

## 📚 Limitations and Future Improvements

- The kubeadm lab has one control plane, local-path storage, and a single-node Elasticsearch setup; it is not highly available.
- Public ingress, TLS, durable centralized storage, backup/restore, alert routing, and production IAM threat modeling need account-specific design.
- The demo trace exporter is intentionally small; replace it with OpenTelemetry SDK instrumentation before using it as a reference for production telemetry.
- Add application-level load/integration tests, image signing, SBOM publication, policy checks, and a dedicated staging approval workflow.
- Consider managed Kubernetes (EKS), GitOps (Argo CD), external secret management, and multi-AZ persistent storage for a production-oriented evolution.

## 👨‍💻 Author

**Padigundla Ganesh** — Cloud and DevOps engineering, Infrastructure as Code, Kubernetes, automation, and observability.

- [GitHub](https://github.com/PADIGUNDLA)
- [LinkedIn](https://www.linkedin.com/in/padigundla-ganesh-aab241258)

## 📄 License

This project is licensed under the MIT License. See [LICENSE](LICENSE).
