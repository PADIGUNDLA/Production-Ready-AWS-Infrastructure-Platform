variable "name" {
  description = "Name prefix for the launch template and application instances."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type used by the launch template."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^[a-z][0-9][a-z0-9.]+$", var.instance_type))
    error_message = "instance_type must be a valid EC2 instance type."
  }
}

variable "security_group_id" {
  description = "Application security group ID."
  type        = string
}

variable "instance_profile_name" {
  description = "IAM instance profile attached to application instances."
  type        = string
}

variable "user_data" {
  description = "Linux bootstrap script rendered by the calling environment."
  type        = string

  validation {
    condition     = length(trimspace(var.user_data)) > 0
    error_message = "user_data must not be empty."
  }
}

variable "root_volume_size" {
  description = "Encrypted gp3 root volume size in GiB."
  type        = number
  default     = 10

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 100
    error_message = "root_volume_size must be between 8 and 100 GiB."
  }
}

variable "detailed_monitoring" {
  description = "Enable billable one-minute EC2 detailed monitoring."
  type        = bool
  default     = false
}
