resource "aws_sns_topic" "alarms" {
  name              = var.name
  kms_master_key_id = "alias/aws/sns"

  tags = {
    Name = var.name
  }
}

resource "aws_sns_topic_subscription" "email" {
  count = var.email_address == "" ? 0 : 1

  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.email_address
}
