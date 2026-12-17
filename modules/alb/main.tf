resource "aws_security_group" "this" {
  name        = "${var.name_prefix}-alb-sg"
  description = "Allow public traffic to the application load balancer"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-alb-sg"
  })
}

resource "aws_lb" "this" {
  name                       = "${var.name_prefix}-alb"
  internal                   = false
  load_balancer_type         = "application"
  drop_invalid_header_fields = true
  security_groups            = [aws_security_group.this.id]
  subnets                    = var.public_subnet_ids

  timeouts {
    create = "30m"
    update = "30m"
    delete = "30m"
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-alb"
  })
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  dynamic "default_action" {
    for_each = var.certificate_arn != null && var.http_redirect_to_https ? [1] : []

    content {
      type = "redirect"

      redirect {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
  }

  dynamic "default_action" {
    for_each = !(var.certificate_arn != null && var.http_redirect_to_https) && var.default_target_group_arn != null ? [1] : []

    content {
      type             = "forward"
      target_group_arn = var.default_target_group_arn
    }
  }

  dynamic "default_action" {
    for_each = !(var.certificate_arn != null && var.http_redirect_to_https) && var.default_target_group_arn == null ? [1] : []

    content {
      type = "fixed-response"

      fixed_response {
        content_type = "text/plain"
        message_body = var.default_fixed_message
        status_code  = var.default_fixed_status_code
      }
    }
  }
}

resource "aws_lb_listener" "https" {
  count = var.certificate_arn != null ? 1 : 0

  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  certificate_arn   = var.certificate_arn
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"

  dynamic "default_action" {
    for_each = var.default_target_group_arn != null ? [1] : []

    content {
      type             = "forward"
      target_group_arn = var.default_target_group_arn
    }
  }

  dynamic "default_action" {
    for_each = var.default_target_group_arn == null ? [1] : []

    content {
      type = "fixed-response"

      fixed_response {
        content_type = "text/plain"
        message_body = var.default_fixed_message
        status_code  = var.default_fixed_status_code
      }
    }
  }
}
