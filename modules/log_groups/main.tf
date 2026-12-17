locals {
  log_group_names = {
    for name, service in var.services :
    name => coalesce(try(service.log_group_name, null), "/ecs/${var.name_prefix}/${name}")
  }
}

resource "aws_cloudwatch_log_group" "service" {
  for_each = var.services

  name              = local.log_group_names[each.key]
  retention_in_days = var.log_retention_days

  tags = merge(var.tags, {
    Name    = local.log_group_names[each.key]
    Service = each.key
  })
}
