variable "name" {
  description = "Name prefix for the RDS subnet group."
  type        = string
}

variable "identifier" {
  description = "Unique lowercase RDS instance identifier."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,62}$", var.identifier))
    error_message = "identifier must start with a lowercase letter and contain only lowercase letters, digits, or hyphens."
  }
}

variable "subnet_ids" {
  description = "Database subnet IDs in at least two availability zones."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "RDS requires isolated subnets in at least two availability zones."
  }
}

variable "security_group_id" {
  description = "Security group allowing database ingress only from the application tier."
  type        = string
}

variable "instance_class" {
  description = "RDS PostgreSQL instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "engine_version" {
  description = "Optional PostgreSQL engine version; empty selects the AWS default."
  type        = string
  default     = ""
}

variable "allocated_storage" {
  description = "Initial encrypted gp3 storage allocation in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "allocated_storage must be at least 20 GiB for gp3 RDS storage."
  }
}

variable "max_allocated_storage" {
  description = "Autoscaling storage ceiling in GiB; set 0 to disable storage autoscaling."
  type        = number
  default     = 100
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  default     = "app"
}

variable "master_username" {
  description = "Master database username; its password is managed by RDS in Secrets Manager."
  type        = string
  default     = "platform_admin"
}

variable "multi_az" {
  description = "Provision a standby instance in another AZ at additional cost."
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Number of days to retain automated backups."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 35
    error_message = "backup_retention_days must be between 1 and 35."
  }
}

variable "deletion_protection" {
  description = "Enable RDS deletion protection."
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip the final snapshot when the RDS instance is deleted."
  type        = bool
  default     = false
}

variable "final_snapshot_identifier" {
  description = "Unique final snapshot identifier when final snapshots are enabled."
  type        = string
  default     = ""

  validation {
    condition     = var.skip_final_snapshot || can(regex("^[a-z][a-z0-9-]{0,62}$", var.final_snapshot_identifier))
    error_message = "Provide a valid final_snapshot_identifier unless skip_final_snapshot is true."
  }
}
