output "instance_profile_name" {
  description = "Instance profile attached to application instances."
  value       = aws_iam_instance_profile.ec2.name
}

output "role_arn" {
  description = "ARN of the EC2 instance role."
  value       = aws_iam_role.ec2.arn
}
