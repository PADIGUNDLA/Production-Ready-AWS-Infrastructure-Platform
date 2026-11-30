output "launch_template_id" {
  description = "ID of the EC2 launch template."
  value       = aws_launch_template.app.id
}

output "launch_template_latest_version" {
  description = "Latest version of the EC2 launch template."
  value       = aws_launch_template.app.latest_version
}
