output "role_arn" {
  description = "IAM role ARN for GitHub Actions application deployments."
  value       = var.enabled ? aws_iam_role.deploy[0].arn : null
}

output "role_name" {
  description = "IAM role name for GitHub Actions application deployments."
  value       = var.enabled ? aws_iam_role.deploy[0].name : null
}

output "oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN used by the deploy role."
  value       = var.enabled ? local.oidc_provider_arn : null
}
