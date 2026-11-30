# Cost estimation and cost controls

## Estimate before deployment

No resources have been deployed, and no account-specific pricing, discounts, or usage has been measured. Therefore this guide does not claim an AWS bill or quote. Before approval, model the exact region, instance sizes, operating hours, transfer, storage, and retention in the [AWS Pricing Calculator](https://calculator.aws/). Revisit the estimate after deployment with AWS Cost Explorer and billing data.

The dev and prod inputs intentionally differ:

| Cost driver | Development defaults | Production defaults |
| --- | --- | --- |
| EC2 | `t3.micro`, desired capacity 2, autoscaling max 4 | `t3.small`, desired capacity 2, autoscaling max 6 |
| NAT gateway | One shared gateway | One gateway per AZ (two) |
| RDS | `db.t4g.micro`, single AZ | `db.t4g.medium`, Multi-AZ |
| RDS storage | Encrypted gp3, 20 GiB initial, autoscaling ceiling 100 GiB | Same initial allocation and ceiling |
| RDS backups | Seven-day retention | Seven-day retention plus a final snapshot on deletion |
| ALB | Always on in two public subnets | Always on in two public subnets |
| Monitoring | Three CloudWatch alarms, dashboard, PostgreSQL/upgrade logs | Same |
| VPC flow logs | Disabled by default | Enabled with 30-day CloudWatch Logs retention |
| DNS | Disabled unless configured | Disabled unless configured |

These are configuration defaults, not a pricing estimate. Prices vary by region, date, tenancy, purchase option, traffic, and free-tier eligibility. Production defaults can be materially more expensive than development.

## Resources that can incur charges

- **NAT gateways:** hourly charge plus processed-data charges, cross-AZ traffic, and public IPv4 address charges. Development routes both app AZs through one NAT; this saves fixed gateway cost but creates an AZ dependency and can incur cross-AZ transfer. Production uses a NAT per AZ.
- **EC2 and Auto Scaling:** instances incur charges while running; scaling increases count and cost. The development desired count is two, so it is not a zero-cost idle environment.
- **Application Load Balancer:** hourly and LCU usage charges; public IPv4 and data processed may add cost.
- **RDS:** database instance hours, provisioned gp3 storage, I/O, backups beyond included allowances, retained snapshots, and Multi-AZ standby capacity.
- **Secrets Manager:** RDS-managed secret storage and API requests may be chargeable.
- **CloudWatch:** alarms, dashboard, metric ingestion, and exported RDS log storage/ingestion can incur charges. Standard AWS service metrics may have different pricing from custom metrics.
- **VPC Flow Logs:** production records all VPC traffic to CloudWatch Logs; ingestion and 30-day retention are billable.
- **S3 backend:** state storage, versioned object storage, API requests, and lockfile objects incur charges. Enable versioning and lifecycle policies carefully; do not expire active state.
- **Route 53 and data transfer:** optional DNS queries, hosted-zone fees, internet egress, and cross-AZ traffic may incur charges.
- **Other:** snapshots and any manually created state/bootstrap resources can continue to cost money after application changes.

## Cost controls

1. Start with `dev`, set the smallest workload-appropriate sizes, and scale only after observing metrics.
2. Use a single shared NAT only for non-critical development workloads; evaluate the AZ and cross-AZ trade-off before approving it.
3. Configure a billing budget and anomaly alert in the AWS account separately from this stack.
4. Review the plan for instance count, NAT/EIP count, RDS Multi-AZ, storage, logs, and replacement resources.
5. Avoid leaving development workloads running when not needed, but do not destroy resources without explicit approval and a backup review.
6. Reconcile estimates against Cost Explorer after an approved deployment.

## Estimate worksheet

For each resource, use the selected AWS region and expected monthly hours (up to approximately 730 hours for a continuously running month): EC2 instance-hours and EBS; NAT gateway-hours plus GB processed; ALB hours and LCUs; RDS instance-hours plus storage, I/O, and backup storage; log ingestion/storage and alarm/dashboard charges; Secrets Manager; S3 state; and data transfer. Add applicable taxes, discounts, public IPv4, snapshots, and shared account costs.
