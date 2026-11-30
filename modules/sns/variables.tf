variable "name" {
  description = "Name of the CloudWatch alarm notification topic."
  type        = string
}

variable "email_address" {
  description = "Optional email subscription endpoint; the recipient must confirm the subscription."
  type        = string
  default     = ""

  validation {
    condition     = var.email_address == "" || can(regex("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", var.email_address))
    error_message = "email_address must be empty or a valid email address."
  }
}
