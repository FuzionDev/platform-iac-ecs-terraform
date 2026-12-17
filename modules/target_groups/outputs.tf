output "target_group_arns" {
  description = "Target group ARNs keyed by service name."
  value       = { for name, tg in aws_lb_target_group.service : name => tg.arn }
}

output "target_group_names" {
  description = "Target group names keyed by service name."
  value       = { for name, tg in aws_lb_target_group.service : name => tg.name }
}
