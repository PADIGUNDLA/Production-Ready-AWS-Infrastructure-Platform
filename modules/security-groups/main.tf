locals {
  public_listener_rules = flatten([
    for port in [80, 443] : [
      for index, cidr in var.public_ingress_cidrs : {
        key  = "${port}-${index}"
        port = port
        cidr = cidr
      }
    ]
  ])
}

resource "aws_security_group" "alb" {
  #checkov:skip=CKV2_AWS_5: This group is passed to the public ALB through the composed platform module; Checkov does not trace the module input.
  name        = "${var.name}-alb"
  description = "Public web ingress to the application load balancer."
  vpc_id      = var.vpc_id
  egress {
    description     = "Forward web traffic to the application fleet"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  tags = {
    Name = "${var.name}-alb"
    Tier = "public"
  }
}

resource "aws_security_group" "app" {
  #checkov:skip=CKV2_AWS_5: This group is assigned through the launch template in the composed platform module; Checkov does not trace the module input.
  name        = "${var.name}-app"
  description = "Application traffic from the load balancer only."
  vpc_id      = var.vpc_id
  egress {
    description = "HTTPS for package updates and Systems Manager"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description     = "PostgreSQL to the database tier"
    from_port       = var.database_port
    to_port         = var.database_port
    protocol        = "tcp"
    security_groups = [aws_security_group.database.id]
  }

  tags = {
    Name = "${var.name}-app"
    Tier = "application"
  }
}

resource "aws_security_group" "database" {
  #checkov:skip=CKV2_AWS_5: This group is assigned to RDS through the composed platform module; Checkov does not trace the module input.
  name        = "${var.name}-database"
  description = "Database access from the application security group only."
  vpc_id      = var.vpc_id
  egress      = []

  tags = {
    Name = "${var.name}-database"
    Tier = "database"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_public" {
  for_each = {
    for rule in local.public_listener_rules : rule.key => rule
  }

  security_group_id = aws_security_group.alb.id
  description       = "Public listener port ${each.value.port}"
  ip_protocol       = "tcp"
  from_port         = each.value.port
  to_port           = each.value.port
  cidr_ipv4         = each.value.cidr

  tags = {
    Name = "${var.name}-alb-${each.key}"
  }
}

resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  #checkov:skip=CKV_AWS_260: Ingress references only the ALB security group; it does not allow a public CIDR.
  security_group_id            = aws_security_group.app.id
  referenced_security_group_id = aws_security_group.alb.id
  description                  = "HTTP from the application load balancer"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80

  tags = {
    Name = "${var.name}-app-from-alb"
  }
}

resource "aws_vpc_security_group_ingress_rule" "database_from_app" {
  security_group_id            = aws_security_group.database.id
  referenced_security_group_id = aws_security_group.app.id
  description                  = "PostgreSQL from the application tier only"
  ip_protocol                  = "tcp"
  from_port                    = var.database_port
  to_port                      = var.database_port

  tags = {
    Name = "${var.name}-database-from-app"
  }
}
