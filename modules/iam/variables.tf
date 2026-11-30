variable "name" {
  description = "Prefix used for IAM role and instance profile names."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9+=,.@_-]{1,48}$", var.name))
    error_message = "name must be a valid IAM role name prefix with no more than 48 characters."
  }
}
