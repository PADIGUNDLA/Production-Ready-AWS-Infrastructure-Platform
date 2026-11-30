variable "aws_region" {
  description = "AWS region for this environment."
  type        = string
  default     = "ap-south-1"
}

variable "aws_profile" {
  description = "Optional AWS CLI profile name; leave empty to use the standard credential chain."
  type        = string
  default     = ""
}

variable "project_name" {
  description = "Prefix used for resource names."
  type        = string
  default     = "aws-platform"
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the VPC."
  type        = string
  default     = "10.30.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Two public subnet CIDR blocks, one per availability zone."
  type        = list(string)
  default     = ["10.30.0.0/24", "10.30.1.0/24"]
}

variable "app_subnet_cidrs" {
  description = "Two private application subnet CIDR blocks."
  type        = list(string)
  default     = ["10.30.10.0/24", "10.30.11.0/24"]
}

variable "database_subnet_cidrs" {
  description = "Two isolated database subnet CIDR blocks."
  type        = list(string)
  default     = ["10.30.20.0/24", "10.30.21.0/24"]
}

variable "nat_gateway_per_az" {
  description = "Create one NAT gateway per AZ for higher availability at additional cost."
  type        = bool
  default     = true
}

variable "enable_vpc_flow_logs" {
  description = "Send VPC flow logs to CloudWatch Logs; ingestion and storage are billable."
  type        = bool
  default     = true
}

variable "instance_type" {
  description = "EC2 instance type for the application fleet."
  type        = string
  default     = "t3.small"
}

variable "asg_min_size" {
  description = "Minimum number of application instances."
  type        = number
  default     = 2
}

variable "asg_desired_capacity" {
  description = "Initial desired number of application instances."
  type        = number
  default     = 2
}

variable "asg_max_size" {
  description = "Maximum number of application instances."
  type        = number
  default     = 6
}

variable "database_instance_class" {
  description = "RDS PostgreSQL instance class."
  type        = string
  default     = "db.t4g.medium"
}

variable "database_multi_az" {
  description = "Enable a standby database in another AZ; increases cost."
  type        = bool
  default     = true
}

variable "database_deletion_protection" {
  description = "Prevent accidental database deletion."
  type        = bool
  default     = true
}

variable "database_skip_final_snapshot" {
  description = "Skip the final RDS snapshot when deleting the database."
  type        = bool
  default     = false
}

variable "database_final_snapshot_id" {
  description = "Unique final snapshot identifier, required when final snapshots are enabled."
  type        = string
  default     = "aws-platform-prod-final"
}

variable "alert_email" {
  description = "Optional email address for SNS alarm notifications."
  type        = string
  default     = ""
}

variable "certificate_arn" {
  description = "Optional ACM certificate ARN for an HTTPS ALB listener."
  type        = string
  default     = ""
}

variable "enable_route53" {
  description = "Create an optional Route 53 alias record."
  type        = bool
  default     = false
}

variable "route53_zone_id" {
  description = "Existing public hosted zone ID; required when Route 53 is enabled."
  type        = string
  default     = ""
}

variable "route53_record_name" {
  description = "Fully qualified DNS record name; required when Route 53 is enabled."
  type        = string
  default     = ""
}
