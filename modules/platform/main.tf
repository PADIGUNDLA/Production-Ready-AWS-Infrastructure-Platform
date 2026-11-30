locals {
  name = "${var.project_name}-${var.environment}"
}

module "vpc" {
  source = "../vpc"

  name                  = local.name
  vpc_cidr              = var.vpc_cidr
  public_subnet_cidrs   = var.public_subnet_cidrs
  app_subnet_cidrs      = var.app_subnet_cidrs
  database_subnet_cidrs = var.database_subnet_cidrs
  nat_gateway_per_az    = var.nat_gateway_per_az
  enable_flow_logs      = var.enable_vpc_flow_logs
}

module "security_groups" {
  source = "../security-groups"

  name   = local.name
  vpc_id = module.vpc.vpc_id
}

module "iam" {
  source = "../iam"

  name = local.name
}

module "rds" {
  source = "../rds"

  name                      = local.name
  identifier                = "${local.name}-db"
  subnet_ids                = module.vpc.database_subnet_ids
  security_group_id         = module.security_groups.database_security_group_id
  instance_class            = var.database_instance_class
  multi_az                  = var.database_multi_az
  deletion_protection       = var.database_deletion_protection
  skip_final_snapshot       = var.database_skip_final_snapshot
  final_snapshot_identifier = var.database_final_snapshot_id
}

module "ec2" {
  source = "../ec2"

  name                  = local.name
  instance_type         = var.instance_type
  security_group_id     = module.security_groups.app_security_group_id
  instance_profile_name = module.iam.instance_profile_name
  user_data = templatefile("${path.root}/../../application/app.sh", {
    project_name = local.name
    environment  = var.environment
    index_html   = file("${path.root}/../../application/index.html")
  })
}

module "alb" {
  source = "../alb"

  name              = local.name
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  security_group_id = module.security_groups.alb_security_group_id
  certificate_arn   = var.certificate_arn
}

module "autoscaling" {
  source = "../autoscaling"

  name               = "${local.name}-app"
  environment        = var.environment
  launch_template_id = module.ec2.launch_template_id
  private_subnet_ids = module.vpc.app_subnet_ids
  target_group_arn   = module.alb.target_group_arn
  min_size           = var.asg_min_size
  desired_capacity   = var.asg_desired_capacity
  max_size           = var.asg_max_size
}

module "sns" {
  source = "../sns"

  name          = "${local.name}-alarms"
  email_address = var.alert_email
}

module "cloudwatch" {
  source = "../cloudwatch"

  name                     = "${local.name}-dashboard"
  aws_region               = var.aws_region
  sns_topic_arn            = module.sns.topic_arn
  autoscaling_group_name   = module.autoscaling.autoscaling_group_name
  load_balancer_arn_suffix = module.alb.load_balancer_arn_suffix
  database_identifier      = module.rds.instance_identifier
}

module "route53" {
  count  = var.enable_route53 ? 1 : 0
  source = "../route53"

  hosted_zone_id         = var.route53_zone_id
  record_name            = var.route53_record_name
  load_balancer_dns_name = module.alb.load_balancer_dns_name
  load_balancer_zone_id  = module.alb.load_balancer_zone_id
}
