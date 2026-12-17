locals {
  target_group_names = {
    for name, service in var.services :
    name => coalesce(try(service.target_group_name, null), "${substr(var.name_prefix, 0, 16)}-${substr(name, 0, 12)}")
  }
}

resource "aws_lb_target_group" "service" {
  for_each = var.services

  name                 = local.target_group_names[each.key]
  port                 = each.value.container_port
  protocol             = "HTTP"
  target_type          = "ip"
  vpc_id               = var.vpc_id
  deregistration_delay = 30

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = coalesce(try(each.value.health_check_matcher, null), "200-399")
    path                = each.value.health_check_path
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = coalesce(try(each.value.health_check_unhealthy_threshold, null), 3)
  }

  tags = merge(var.tags, {
    Name    = local.target_group_names[each.key]
    Service = each.key
  })
}
