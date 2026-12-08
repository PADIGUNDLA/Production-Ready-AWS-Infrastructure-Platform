# Interview guide

These answers describe the checked-in configuration. They do not imply that the AWS stack or Kubernetes lab has been deployed.

## AWS and Terraform

1. **What does the web-platform Terraform root create?** It composes modules for VPC networking, security groups, an ALB, private EC2 Auto Scaling, PostgreSQL RDS, IAM/SSM, CloudWatch, SNS, and optional Route 53.
2. **Why use separate dev and prod roots?** They share module code but keep state and environment sizing/availability settings independent.
3. **How are subnets divided?** Two public subnets host the ALB and NAT gateways, two private application subnets host the ASG, and two isolated database subnets host RDS.
4. **How does application traffic reach EC2?** The public ALB forwards HTTP to the target group. The app ingress rule trusts the ALB security group, not a public CIDR.
5. **Why does the app tier use NAT?** Private instances need outbound access for package/bootstrap and SSM traffic. A VPC endpoint design could reduce NAT dependency and data-processing costs.
6. **What is the dev/prod NAT tradeoff?** Dev defaults to one shared NAT for lower fixed cost but with an AZ dependency and possible cross-AZ traffic; prod defaults to a NAT per AZ.
7. **Why are database subnets isolated?** Their route tables have no internet default route. RDS is also marked not publicly accessible.
8. **How is PostgreSQL ingress restricted?** The database security-group ingress references only the application security group on the configured database port.
9. **Does the web app use RDS?** No. The Terraform provisions a private database, but the sample Nginx web page does not connect to it.
10. **How is the RDS password handled?** RDS manages the master password in Secrets Manager; Terraform outputs its ARN, not its value. No app secret-read role is configured.
11. **What protects the EC2 metadata service?** The launch template requires IMDSv2 tokens and uses a hop limit of one.
12. **How are instances managed without SSH?** An instance profile attaches `AmazonSSMManagedInstanceCore`; the web-platform SG does not add SSH ingress.
13. **How is the Terraform state protected?** The examples use a dedicated S3 backend, encryption, separate keys, and S3 native lockfiles. The operator must create and harden the bucket.
14. **Why native lockfiles instead of DynamoDB?** The backend sets `use_lockfile = true` and Terraform requires version 1.10 or newer; a separate DynamoDB lock table is unnecessary for this setup.
15. **What is the ASG health and scaling behavior?** The group uses ELB health checks and a target-tracking policy on average CPU. Desired capacity is ignored for drift so scaling activity is not continually reset.
16. **How is database availability configured?** Dev defaults to single-AZ and prod to Multi-AZ. Multi-AZ improves availability but increases cost; neither setting was verified in a live account.

## Security and operations

17. **What does the CloudWatch module observe?** EC2 average CPU, ALB 5xx/response time, and RDS CPU, with CPU/5xx alarms published to the SNS topic.
18. **What does VPC Flow Logs do here?** In the web platform they can send all VPC traffic records to a 30-day CloudWatch log group; dev defaults off and prod defaults on.
19. **Does the ALB always use HTTPS?** No. With no certificate ARN, HTTP forwards directly. An existing ACM ARN enables HTTPS and makes HTTP redirect to it.
20. **How is Route 53 configured?** It is optional and aliases an existing record in an existing hosted zone to the ALB; it is disabled by default.
21. **Why is the lab called optional?** It is a separate Terraform root with five private EC2 nodes, NAT, and its own costs/state; it is not required to run the local app or web-platform configuration.
22. **What limits the Kubernetes lab's availability?** It has one control plane and local-path storage; it is a demonstration cluster, not an HA control plane or durable storage design.
23. **What can Jenkins change?** It can publish an image and Helm-deploy to the configured namespace only on `main` when `RELEASE_AND_DEPLOY` is manually selected. The default is false.
24. **What permissions does the Jenkins Kubernetes identity have?** Ansible binds its service account to the `admin` ClusterRole within `devops-demo` namespace. This is namespace-scoped but broad and should be narrowed for a real service.
25. **What is the local Jenkins Docker socket risk?** Mounting `/var/run/docker.sock` gives Jenkins high control over the host's Docker daemon, so the provided Compose setup is for a trusted local sandbox only.

## Application, CI, and observability

26. **What endpoints does the Go service expose?** `/healthz`, `/readyz`, `/metrics`, and `/` for the dashboard.
27. **What are the limits of its latency metric?** It exports a cumulative request-duration sum, not histogram buckets; it cannot report a valid p95 latency by itself.
28. **How do local telemetry signals flow?** Prometheus scrapes metrics, Fluent Bit forwards container stdout logs to Elasticsearch/Kibana, and the app sends OTLP/HTTP spans through the Collector to Jaeger.
29. **What does GitHub Actions deploy?** Nothing. It validates Terraform, Go, Docker build, Helm, Ansible syntax, and Compose configuration with read-only repository permissions.
30. **Which checks have actually been run in this workspace?** Terraform formatting, Go tests/vet/build, Helm lint, and Helm rendering passed. Terraform init could not download providers due network restrictions; Python, TFLint, Checkov, Docker, and Ansible are unavailable. No AWS or cluster deployment was performed.

## Three-minute project explanation

> I built a portfolio platform that demonstrates two related but separate AWS workflows. The main Terraform track composes reusable modules into dev and prod roots. It places a public ALB in two public subnets, an EC2 Auto Scaling application tier in private subnets, and PostgreSQL in isolated subnets. Security groups use references between tiers, instances use SSM and IMDSv2, and database credentials are managed by RDS in Secrets Manager. CloudWatch alarms and an SNS topic provide a basic operations path. Dev uses a shared NAT and single-AZ RDS by default to reduce cost; prod defaults to NAT per AZ, Multi-AZ RDS, and VPC Flow Logs.
>
> The repository also has an optional, separate private EC2 kubeadm lab configured by Ansible. A small Go service has health endpoints, Prometheus metrics, JSON logs, and a lightweight OTLP trace exporter. Docker Compose runs the app and a local metrics, logs, and traces stack. GitHub Actions validates code and configuration, while Jenkins builds and scans the image. Publishing and Helm deployment are protected by a manual opt-in parameter. I have not deployed these stacks to AWS, so I distinguish checked-in configuration and local checks from live runtime evidence. The next engineering step would be a reviewed plan in a disposable AWS account, then application/database integration with a deliberately scoped secret policy and tested backup/restore process.

## Resume bullets grounded in implementation

- Built reusable Terraform modules and isolated dev/prod roots for a two-AZ AWS web platform with ALB, private Auto Scaling, and PostgreSQL RDS.
- Applied network controls using tiered subnet route tables and security-group references; configured private RDS, encrypted storage, IMDSv2, and SSM instance access.
- Added CloudWatch dashboards and alarms with SNS notifications, plus optional VPC Flow Logs and Route 53/ACM inputs.
- Implemented GitHub Actions validation and a Jenkins pipeline for Go checks, container build, Trivy scan, and manually gated registry/Helm release.
- Packaged a Go dashboard with health endpoints, Prometheus exposition, structured logs, and OTLP traces; configured local Prometheus/Grafana, Fluent Bit/Elasticsearch, and OpenTelemetry/Jaeger.
