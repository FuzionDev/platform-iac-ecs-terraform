locals {
  service_names = sort(keys(var.services))
  service_ports = toset([
    for service in values(var.services) : tostring(service.container_port)
  ])

  listener_priorities = {
    for index, name in local.service_names :
    name => coalesce(var.services[name].listener_priority, 100 + index)
  }

  routed_services = {
    for name, service in var.services :
    name => service
    if length(service.path_patterns) > 0 || length(service.host_headers) > 0
  }
}

resource "aws_security_group" "service" {
  #checkov:skip=CKV_AWS_382:Outbound to any address is needed for image pulls, package installs and AWS APIs.
  name        = "${var.name_prefix}-service-sg"
  description = "Allow ALB traffic to ECS services"
  vpc_id      = var.vpc_id

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-service-sg"
  })
}

resource "aws_security_group_rule" "service_from_alb" {
  for_each = local.service_ports

  type                     = "ingress"
  description              = "Allow ALB to reach ECS service port ${each.value}"
  from_port                = tonumber(each.value)
  to_port                  = tonumber(each.value)
  protocol                 = "tcp"
  security_group_id        = aws_security_group.service.id
  source_security_group_id = var.alb_security_group_id
}

resource "aws_ecs_task_definition" "service" {
  for_each = var.services

  family                   = "${var.name_prefix}-${each.key}"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = tostring(each.value.cpu)
  memory                   = tostring(each.value.memory)
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arns[each.key]

  container_definitions = jsonencode([
    merge(
      {
        name      = each.key
        image     = var.service_image_uris[each.key]
        essential = each.value.essential

        portMappings = [
          {
            containerPort = each.value.container_port
            hostPort      = each.value.container_port
            protocol      = "tcp"
          }
        ]

        environment = [
          for env_name in sort(keys(each.value.environment)) : {
            name  = env_name
            value = each.value.environment[env_name]
          }
        ]

        secrets = lookup(var.container_secrets, each.key, [])

        logConfiguration = {
          logDriver = "awslogs"
          options = {
            awslogs-group         = var.log_group_names[each.key]
            awslogs-region        = var.aws_region
            awslogs-stream-prefix = each.key
          }
        }
      },
      each.value.command == null ? {} : { command = each.value.command },
      each.value.entry_point == null ? {} : { entryPoint = each.value.entry_point }
    )
  ])

  tags = merge(var.tags, {
    Service = each.key
  })
}

resource "aws_ecs_service" "service" {
  for_each = var.services

  name                               = "${var.name_prefix}-${each.key}"
  cluster                            = var.cluster_id
  task_definition                    = aws_ecs_task_definition.service[each.key].arn
  desired_count                      = each.value.desired_count
  launch_type                        = "FARGATE"
  enable_execute_command             = each.value.enable_execute_command
  deployment_minimum_healthy_percent = each.value.deployment_minimum_healthy_percent
  deployment_maximum_percent         = each.value.deployment_maximum_percent
  health_check_grace_period_seconds  = coalesce(each.value.health_check_grace_period_seconds, 0)

  network_configuration {
    security_groups  = [aws_security_group.service.id]
    subnets          = each.value.assign_public_ip ? var.public_subnet_ids : var.private_subnet_ids
    assign_public_ip = each.value.assign_public_ip
  }

  load_balancer {
    target_group_arn = var.target_group_arns[each.key]
    container_name   = each.key
    container_port   = each.value.container_port
  }

  tags = merge(var.tags, {
    Service = each.key
  })
}

resource "aws_lb_listener_rule" "http_service" {
  for_each = var.create_http_listener_rules ? local.routed_services : {}

  listener_arn = var.http_listener_arn
  priority     = local.listener_priorities[each.key]

  action {
    type             = "forward"
    target_group_arn = var.target_group_arns[each.key]
  }

  dynamic "condition" {
    for_each = length(each.value.path_patterns) > 0 ? [each.value.path_patterns] : []

    content {
      path_pattern {
        values = condition.value
      }
    }
  }

  dynamic "condition" {
    for_each = length(each.value.host_headers) > 0 ? [each.value.host_headers] : []

    content {
      host_header {
        values = condition.value
      }
    }
  }

  dynamic "transform" {
    for_each = each.value.url_rewrite == null ? [] : [each.value.url_rewrite]

    content {
      type = "url-rewrite"

      url_rewrite_config {
        rewrite {
          regex   = transform.value.regex
          replace = transform.value.replace
        }
      }
    }
  }
}

resource "aws_lb_listener_rule" "https_service" {
  for_each = var.create_https_listener_rules ? local.routed_services : {}

  listener_arn = var.https_listener_arn
  priority     = local.listener_priorities[each.key]

  action {
    type             = "forward"
    target_group_arn = var.target_group_arns[each.key]
  }

  dynamic "condition" {
    for_each = length(each.value.path_patterns) > 0 ? [each.value.path_patterns] : []

    content {
      path_pattern {
        values = condition.value
      }
    }
  }

  dynamic "condition" {
    for_each = length(each.value.host_headers) > 0 ? [each.value.host_headers] : []

    content {
      host_header {
        values = condition.value
      }
    }
  }

  dynamic "transform" {
    for_each = each.value.url_rewrite == null ? [] : [each.value.url_rewrite]

    content {
      type = "url-rewrite"

      url_rewrite_config {
        rewrite {
          regex   = transform.value.regex
          replace = transform.value.replace
        }
      }
    }
  }
}
