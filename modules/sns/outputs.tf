output "topic_arn" {
  description = "ARN of the CloudWatch alarm notification topic."
  value       = aws_sns_topic.alarms.arn
}
