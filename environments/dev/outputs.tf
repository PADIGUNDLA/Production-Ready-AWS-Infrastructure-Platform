output "load_balancer_dns_name" {
  description = "DNS name of the public application load balancer."
  value       = module.platform.load_balancer_dns_name
}

output "database_endpoint" {
  description = "Private RDS endpoint; credentials are managed by RDS in Secrets Manager."
  value       = module.platform.database_endpoint
}

output "database_secret_arn" {
  description = "ARN of the RDS-managed master secret."
  value       = module.platform.database_secret_arn
}

output "autoscaling_group_name" {
  description = "Name of the application Auto Scaling group."
  value       = module.platform.autoscaling_group_name
}
