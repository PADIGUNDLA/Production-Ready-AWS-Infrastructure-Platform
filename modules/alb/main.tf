resource "aws_lb" "this" {
  #checkov:skip=CKV_AWS_91: ALB access-log buckets add storage and request costs; configure them separately when required by the account's retention policy.
  #checkov:skip=CKV2_AWS_28: AWS WAF is an optional paid integration and is not required for the domainless core deployment.
  #checkov:skip=CKV2_AWS_20: HTTP redirects to HTTPS when an ACM certificate is supplied; the default domainless setup has no certificate.
  name                       = var.name
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [var.security_group_id]
  subnets                    = var.public_subnet_ids
  enable_deletion_protection = true
  drop_invalid_header_fields = true

  tags = {
    Name = var.name
    Tier = "public"
  }
}

resource "aws_lb_target_group" "app" {
  #checkov:skip=CKV_AWS_378: TLS terminates at the ALB; target traffic is restricted to the private VPC and ALB security group.
  name        = "${var.name}-app"
  port        = 80
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = var.vpc_id

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "${var.name}-app"
    Tier = "application"
  }
}

resource "aws_lb_listener" "http" {
  #checkov:skip=CKV_AWS_2: HTTPS is enabled and HTTP redirects when an existing ACM certificate is supplied; domainless core deployment supports HTTP.
  #checkov:skip=CKV_AWS_103: The optional HTTPS listener uses a TLS 1.2+ policy when a certificate ARN is supplied.
  #checkov:skip=CKV2_AWS_20: HTTP redirects to HTTPS when an ACM certificate is supplied; the default domainless setup has no certificate.
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = var.certificate_arn == "" ? "forward" : "redirect"
    target_group_arn = var.certificate_arn == "" ? aws_lb_target_group.app.arn : null

    dynamic "redirect" {
      for_each = var.certificate_arn == "" ? [] : [true]

      content {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
  }
}

resource "aws_lb_listener" "https" {
  count = var.certificate_arn == "" ? 0 : 1

  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  certificate_arn   = var.certificate_arn
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}
