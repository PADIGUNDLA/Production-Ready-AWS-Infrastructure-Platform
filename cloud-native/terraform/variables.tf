variable "aws_region" {
  description = "AWS region for the optional kubeadm demonstration cluster."
  type        = string
  default     = "ap-south-1"
}

variable "aws_profile" {
  description = "Optional AWS CLI profile name."
  type        = string
  default     = ""
}

variable "cluster_name" {
  description = "Lowercase prefix for cluster resources."
  type        = string
  default     = "cloud-native-devops"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,24}$", var.cluster_name))
    error_message = "cluster_name must be 3-25 lowercase letters, digits, or hyphens and start with a letter."
  }
}

variable "vpc_cidr" {
  description = "IPv4 range for the cluster VPC."
  type        = string
  default     = "10.60.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && tonumber(split("/", var.vpc_cidr)[1]) == 16
    error_message = "vpc_cidr must be a valid IPv4 /16 so the private and public /24 subnet ranges fit."
  }
}

variable "management_instance_type" {
  description = "Instance type for the administration and automation node."
  type        = string
  default     = "t3.medium"
}

variable "jenkins_instance_type" {
  description = "Instance type for the Jenkins controller."
  type        = string
  default     = "t3.large"
}

variable "kubernetes_instance_type" {
  description = "Instance type for the single control plane and two workers."
  type        = string
  default     = "t3.large"
}

variable "root_volume_size" {
  description = "Encrypted gp3 root volume size for each node in GiB."
  type        = number
  default     = 40

  validation {
    condition     = var.root_volume_size >= 20 && var.root_volume_size <= 200
    error_message = "root_volume_size must be between 20 and 200 GiB."
  }
}

variable "nat_gateway_per_az" {
  description = "Create one NAT gateway per AZ instead of one shared gateway."
  type        = bool
  default     = false
}
