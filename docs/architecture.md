# Architecture

## Request and network flow

The public Application Load Balancer spans two public subnets and forwards HTTP to EC2 targets in two private application subnets. The Auto Scaling group uses an EC2 launch template, ELB health checks, and target tracking on average CPU. Instances have no public IP, no inbound SSH rule, and require IMDSv2.

The VPC has DNS support and hostnames enabled. Its internet gateway is associated only with the public route table. Application subnets have separate route tables that use either a shared NAT gateway (development default) or one NAT gateway per AZ (production default). Database subnets have dedicated route tables with only the VPC-local route; they have no internet route.

An encrypted PostgreSQL RDS instance is placed in a DB subnet group spanning the isolated subnets. Its security group accepts PostgreSQL only from the application security group. RDS manages the master password in Secrets Manager. The sample web service does not connect to the database; it demonstrates secure network placement without pretending application/database integration is implemented.

Production enables VPC Flow Logs to a 30-day CloudWatch Logs group. Development leaves flow logs disabled by default to avoid log-ingestion charges.

## Trust boundaries

- Internet to ALB: TCP 80; TCP 443 is available for an existing ACM certificate. HTTP redirects to HTTPS only when a certificate ARN is supplied.
- ALB to application: TCP 80, using an ALB security-group reference.
- Application to database: TCP 5432, using an application security-group reference.
- Application outbound: HTTPS through NAT for operating system updates and AWS Systems Manager, plus PostgreSQL to the database security group. Consider VPC endpoints to reduce NAT egress.
- Database outbound: no explicitly declared egress rules. Database subnets have no default route to the internet.
- EC2 management: Systems Manager instance profile; no SSH key material or public instance addresses.

## Availability and state

ALB, application, and DB subnet placement spans two AZs. Application instance count and RDS Multi-AZ settings are environment-specific. The S3 backend is shared only when configured by the operator; separate state keys isolate dev and prod. S3 lockfiles coordinate Terraform writers.

See the root [architecture diagram](../README.md#architecture) and [deployment guide](deployment-guide.md).
