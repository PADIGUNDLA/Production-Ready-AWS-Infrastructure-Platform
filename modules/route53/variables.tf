variable "hosted_zone_id" {
  description = "ID of an existing public Route 53 hosted zone."
  type        = string

  validation {
    condition     = length(trimspace(var.hosted_zone_id)) > 0
    error_message = "hosted_zone_id must be provided when the Route 53 module is enabled."
  }
}

variable "record_name" {
  description = "Fully qualified DNS record name within the hosted zone."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9.-]*[A-Za-z0-9]$", var.record_name))
    error_message = "record_name must be a fully qualified DNS name."
  }
}

variable "load_balancer_dns_name" {
  description = "AWS-generated load balancer DNS name used by the alias record."
  type        = string
}

variable "load_balancer_zone_id" {
  description = "Canonical hosted zone ID of the load balancer."
  type        = string
}
