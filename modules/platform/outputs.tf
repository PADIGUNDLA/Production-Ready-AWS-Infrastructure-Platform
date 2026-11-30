output "load_balancer_dns_name" {
  description = "DNS name of the public application load balancer."
  value       = module.alb.load_balancer_dns_name
}

output "database_endpoint" {
  description = "Private endpoint of the RDS PostgreSQL instance."
  value       = module.rds.endpoint
}

output "database_secret_arn" {
  description = "ARN of the RDS-managed master secret in AWS Secrets Manager."
  value       = module.rds.master_user_secret_arn
}

output "autoscaling_group_name" {
  description = "Name of the application Auto Scaling group."
  value       = module.autoscaling.autoscaling_group_name
}

output "cloudwatch_dashboard_name" {
  description = "CloudWatch dashboard name."
  value       = module.cloudwatch.dashboard_name
}

output "route53_record_fqdn" {
  description = "Optional Route 53 application alias record."
  value       = var.enable_route53 ? module.route53[0].record_fqdn : null
}
