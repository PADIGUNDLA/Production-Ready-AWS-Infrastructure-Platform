output "endpoint" {
  description = "Private RDS endpoint address and port."
  value       = aws_db_instance.this.endpoint
}

output "instance_identifier" {
  description = "RDS database instance identifier."
  value       = aws_db_instance.this.identifier
}

output "master_user_secret_arn" {
  description = "ARN of the RDS-managed master secret in AWS Secrets Manager."
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}
