variable "name" {
  description = "Prefix used for VPC resource names."
  type        = string
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the VPC."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block."
  }
}

variable "public_subnet_cidrs" {
  description = "Two public subnet CIDR blocks, one per availability zone."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_cidrs) == 2 && alltrue([for cidr in var.public_subnet_cidrs : can(cidrnetmask(cidr))])
    error_message = "Provide exactly two valid IPv4 public subnet CIDR blocks."
  }
}

variable "app_subnet_cidrs" {
  description = "Two private application subnet CIDR blocks."
  type        = list(string)

  validation {
    condition     = length(var.app_subnet_cidrs) == 2 && alltrue([for cidr in var.app_subnet_cidrs : can(cidrnetmask(cidr))])
    error_message = "Provide exactly two valid IPv4 application subnet CIDR blocks."
  }
}

variable "database_subnet_cidrs" {
  description = "Two isolated database subnet CIDR blocks."
  type        = list(string)

  validation {
    condition     = length(var.database_subnet_cidrs) == 2 && alltrue([for cidr in var.database_subnet_cidrs : can(cidrnetmask(cidr))])
    error_message = "Provide exactly two valid IPv4 database subnet CIDR blocks."
  }
}

variable "nat_gateway_per_az" {
  description = "Use one NAT gateway per AZ instead of sharing the first AZ's gateway."
  type        = bool
  default     = false
}

variable "enable_flow_logs" {
  description = "Send VPC flow logs to a 30-day CloudWatch Logs group."
  type        = bool
  default     = false
}
