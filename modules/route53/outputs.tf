output "record_fqdn" {
  description = "Fully qualified name of the ALB alias record."
  value       = aws_route53_record.app.fqdn
}
