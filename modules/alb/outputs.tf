output "security_group_id" {
  description = "ALB security group ID."
  value       = aws_security_group.this.id
}

output "dns_name" {
  description = "ALB DNS name."
  value       = aws_lb.this.dns_name
}

output "zone_id" {
  description = "ALB hosted zone ID."
  value       = aws_lb.this.zone_id
}

output "arn_suffix" {
  description = "ALB ARN suffix used by CloudWatch metrics."
  value       = aws_lb.this.arn_suffix
}

output "http_listener_arn" {
  description = "HTTP listener ARN."
  value       = aws_lb_listener.http.arn
}

output "https_listener_arn" {
  description = "HTTPS listener ARN when enabled."
  value       = try(aws_lb_listener.https[0].arn, null)
}

output "arn" {
  description = "ALB ARN."
  value       = aws_lb.this.arn
}
