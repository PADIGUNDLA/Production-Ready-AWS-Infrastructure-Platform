variable "project_name" {
  description = "Short project prefix used in AWS resource names."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,23}$", var.project_name))
    error_message = "project_name must be 2-24 lowercase letters, digits, or hyphens and start with a letter."
  }
}

variable "environment" {
  description = "Deployment environment."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be either dev or prod."
  }
}

variable "aws_region" {
  description = "AWS region used by the CloudWatch dashboard."
  type        = string
  default     = "ap-south-1"
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block assigned to the environment VPC."
  type        = string
}

variable "public_subnet_cidrs" {
  description = "Two public subnet IPv4 CIDR blocks."
  type        = list(string)
}

variable "app_subnet_cidrs" {
  description = "Two private application subnet IPv4 CIDR blocks."
  type        = list(string)
}

variable "database_subnet_cidrs" {
  description = "Two isolated database subnet IPv4 CIDR blocks."
  type        = list(string)
}

variable "nat_gateway_per_az" {
  description = "Provision one NAT gateway in each AZ instead of sharing one gateway."
  type        = bool
  default     = false
}

variable "enable_vpc_flow_logs" {
  description = "Send VPC flow logs to CloudWatch Logs; ingestion and storage are billable."
  type        = bool
  default     = false
}

variable "instance_type" {
  description = "EC2 instance type used by the application fleet."
  type        = string
}

variable "asg_min_size" {
  description = "Minimum number of application instances."
  type        = number
}

variable "asg_desired_capacity" {
  description = "Initial desired capacity for the application group."
  type        = number
}

variable "asg_max_size" {
  description = "Maximum number of application instances."
  type        = number
}

variable "database_instance_class" {
  description = "RDS PostgreSQL instance class."
  type        = string
}

variable "database_multi_az" {
  description = "Enable a multi-AZ database standby at additional cost."
  type        = bool
}

variable "database_deletion_protection" {
  description = "Protect the database against accidental deletion."
  type        = bool
}

variable "database_skip_final_snapshot" {
  description = "Skip the final snapshot when the database is deleted."
  type        = bool
}

variable "database_final_snapshot_id" {
  description = "Final snapshot identifier when final snapshots are enabled."
  type        = string
}

variable "alert_email" {
  description = "Optional email subscription for CloudWatch alarm notifications."
  type        = string
  default     = ""
}

variable "certificate_arn" {
  description = "Optional existing ACM certificate ARN for the ALB HTTPS listener."
  type        = string
  default     = ""
}

variable "enable_route53" {
  description = "Create an optional Route 53 alias record."
  type        = bool
  default     = false
}

variable "route53_zone_id" {
  description = "Existing public hosted zone ID, required when enable_route53 is true."
  type        = string
  default     = ""
}

variable "route53_record_name" {
  description = "Fully qualified DNS record, required when enable_route53 is true."
  type        = string
  default     = ""

  validation {
    condition     = !var.enable_route53 || can(regex("^[A-Za-z0-9][A-Za-z0-9.-]*[A-Za-z0-9]$", var.route53_record_name))
    error_message = "Provide a fully qualified route53_record_name when Route 53 is enabled."
  }
}
