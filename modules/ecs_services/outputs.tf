output "service_security_group_id" {
  description = "ECS service security group ID."
  value       = aws_security_group.service.id
}

output "service_names" {
  description = "ECS service names keyed by logical service name."
  value       = { for name, service in aws_ecs_service.service : name => service.name }
}

output "task_definition_arns" {
  description = "Task definition ARNs keyed by service name."
  value       = { for name, task in aws_ecs_task_definition.service : name => task.arn }
}
