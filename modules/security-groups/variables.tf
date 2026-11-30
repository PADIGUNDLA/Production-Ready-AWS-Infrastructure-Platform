variable "name" {
  description = "Prefix used for security group names."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC hosting the security groups."
  type        = string
}

variable "database_port" {
  description = "Database port permitted from the application security group."
  type        = number
  default     = 5432

  validation {
    condition     = var.database_port >= 1 && var.database_port <= 65535
    error_message = "database_port must be between 1 and 65535."
  }
}

variable "public_ingress_cidrs" {
  description = "CIDR blocks allowed to reach the public HTTP and HTTPS listeners."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
