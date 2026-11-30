variable "name" {
  description = "Name of the application Auto Scaling group."
  type        = string
}

variable "environment" {
  description = "Environment name propagated to instances."
  type        = string
}

variable "launch_template_id" {
  description = "ID of the application launch template."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private application subnet IDs in at least two availability zones."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "The application Auto Scaling group requires private subnets in at least two availability zones."
  }
}

variable "target_group_arn" {
  description = "Application load balancer target group ARN."
  type        = string
}

variable "min_size" {
  description = "Minimum number of application instances."
  type        = number

  validation {
    condition     = var.min_size >= 1
    error_message = "min_size must be at least one."
  }
}

variable "desired_capacity" {
  description = "Initial desired capacity for the application group."
  type        = number

  validation {
    condition     = var.desired_capacity >= var.min_size && var.desired_capacity <= var.max_size
    error_message = "desired_capacity must be between min_size and max_size."
  }
}

variable "max_size" {
  description = "Maximum number of application instances."
  type        = number

  validation {
    condition     = var.max_size >= var.min_size
    error_message = "max_size must be greater than or equal to min_size."
  }
}

variable "target_cpu_utilization" {
  description = "Average CPU target percentage used by target-tracking scaling."
  type        = number
  default     = 60

  validation {
    condition     = var.target_cpu_utilization > 0 && var.target_cpu_utilization <= 100
    error_message = "target_cpu_utilization must be greater than 0 and no greater than 100."
  }
}
