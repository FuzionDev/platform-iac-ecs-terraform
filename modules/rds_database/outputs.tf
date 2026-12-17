output "endpoint" {
  description = "RDS endpoint when enabled."
  value       = try(aws_db_instance.this[0].endpoint, null)
}

output "credentials_secret_arn" {
  description = "Secrets Manager ARN containing database credentials, either RDS-managed or Terraform-generated."
  value       = try(coalesce(try(aws_db_instance.this[0].master_user_secret[0].secret_arn, null), try(aws_secretsmanager_secret.database[0].arn, null)), null)
}

output "master_user_secret_arn" {
  description = "RDS-managed master user secret ARN when manage_master_user_password is enabled."
  value       = try(aws_db_instance.this[0].master_user_secret[0].secret_arn, null)
}

output "security_group_id" {
  description = "Database security group ID when enabled."
  value       = try(aws_security_group.database[0].id, null)
}
