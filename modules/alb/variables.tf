variable "name" {
  description = "Name of the application load balancer."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC hosting the target group."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs in at least two availability zones."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "The public load balancer requires subnets in at least two availability zones."
  }
}

variable "security_group_id" {
  description = "Security group ID assigned to the load balancer."
  type        = string
}

variable "certificate_arn" {
  description = "Optional ACM certificate ARN; enables HTTPS and HTTP-to-HTTPS redirection."
  type        = string
  default     = ""
}
