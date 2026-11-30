variable "name" {
  description = "Prefix used for alarm and dashboard names."
  type        = string
}

variable "aws_region" {
  description = "Region displayed by CloudWatch dashboard widgets."
  type        = string
}

variable "sns_topic_arn" {
  description = "SNS topic ARN receiving alarm actions."
  type        = string
}

variable "autoscaling_group_name" {
  description = "Application Auto Scaling group dimension for EC2 metrics."
  type        = string
}

variable "load_balancer_arn_suffix" {
  description = "Load balancer ARN suffix used by ApplicationELB metrics."
  type        = string
}

variable "database_identifier" {
  description = "RDS instance identifier used by database metrics."
  type        = string
}

variable "ec2_cpu_threshold" {
  description = "Average EC2 CPU alarm threshold in percent."
  type        = number
  default     = 80

  validation {
    condition     = var.ec2_cpu_threshold > 0 && var.ec2_cpu_threshold <= 100
    error_message = "ec2_cpu_threshold must be greater than 0 and no greater than 100."
  }
}

variable "alb_5xx_threshold" {
  description = "ALB HTTP 5xx alarm threshold per five-minute period."
  type        = number
  default     = 10

  validation {
    condition     = var.alb_5xx_threshold > 0
    error_message = "alb_5xx_threshold must be greater than zero."
  }
}

variable "rds_cpu_threshold" {
  description = "Average RDS CPU alarm threshold in percent."
  type        = number
  default     = 80

  validation {
    condition     = var.rds_cpu_threshold > 0 && var.rds_cpu_threshold <= 100
    error_message = "rds_cpu_threshold must be greater than 0 and no greater than 100."
  }
}
