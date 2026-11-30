terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile != "" ? var.aws_profile : null

  default_tags {
    tags = {
      Project     = "production-ready-aws-infrastructure"
      Environment = "prod"
      ManagedBy   = "Terraform"
    }
  }
}

module "platform" {
  source = "../../modules/platform"

  project_name                 = var.project_name
  environment                  = "prod"
  vpc_cidr                     = var.vpc_cidr
  public_subnet_cidrs          = var.public_subnet_cidrs
  app_subnet_cidrs             = var.app_subnet_cidrs
  database_subnet_cidrs        = var.database_subnet_cidrs
  nat_gateway_per_az           = var.nat_gateway_per_az
  enable_vpc_flow_logs         = var.enable_vpc_flow_logs
  instance_type                = var.instance_type
  asg_min_size                 = var.asg_min_size
  asg_desired_capacity         = var.asg_desired_capacity
  asg_max_size                 = var.asg_max_size
  database_instance_class      = var.database_instance_class
  database_multi_az            = var.database_multi_az
  database_deletion_protection = var.database_deletion_protection
  database_skip_final_snapshot = var.database_skip_final_snapshot
  database_final_snapshot_id   = var.database_final_snapshot_id
  alert_email                  = var.alert_email
  certificate_arn              = var.certificate_arn
  enable_route53               = var.enable_route53
  route53_zone_id              = var.route53_zone_id
  route53_record_name          = var.route53_record_name
}
