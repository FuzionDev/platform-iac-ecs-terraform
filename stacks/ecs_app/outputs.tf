output "vpc_id" {
  description = "VPC ID."
  value       = local.network_vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = local.network_public_subnet_ids
}

output "active_public_subnet_ids" {
  description = "Public subnet IDs used by ALB and public ECS services."
  value       = local.active_public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs."
  value       = local.network_private_subnet_ids
}

output "cluster_name" {
  description = "ECS cluster name."
  value       = module.cluster.cluster_name
}

output "alb_dns_name" {
  description = "Application Load Balancer DNS name."
  value       = module.alb.dns_name
}

output "alb_zone_id" {
  description = "Application Load Balancer hosted zone ID."
  value       = module.alb.zone_id
}

output "route53_alias_record_names" {
  description = "Route53 alias records managed for the shared ALB."
  value       = keys(aws_route53_record.alb_alias)
}

output "route53_cname_record_names" {
  description = "Route53 CNAME records managed by the stack."
  value       = keys(aws_route53_record.cname)
}

output "ecr_repository_urls" {
  description = "ECR repository URLs keyed by service name."
  value       = module.ecr.repository_urls
}

output "service_names" {
  description = "ECS service names keyed by logical service name."
  value       = module.services.service_names
}

output "github_deploy_role_arn" {
  description = "IAM role ARN for GitHub Actions service deployments."
  value       = module.github_deploy_iam.role_arn
}

output "github_deploy_oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN used by the deploy role."
  value       = module.github_deploy_iam.oidc_provider_arn
}

output "managed_service_secret_arns" {
  description = "Deprecated compatibility output. Runtime secrets are referenced by existing Secrets Manager names."
  value       = {}
  sensitive   = true
}

output "app_bucket_name" {
  description = "Application S3 bucket name when enabled."
  value       = module.app_bucket.bucket_name
}

output "app_bucket_arn" {
  description = "Application S3 bucket ARN when enabled."
  value       = module.app_bucket.bucket_arn
}

output "app_bucket_kms_key_arn" {
  description = "KMS key ARN used for application S3 bucket encryption."
  value       = module.app_bucket.kms_key_arn
}

output "database_endpoint" {
  description = "RDS endpoint when the optional database is enabled."
  value       = module.database.endpoint
}

output "database_credentials_secret_arn" {
  description = "Secrets Manager ARN containing generated database credentials."
  value       = module.database.credentials_secret_arn
  sensitive   = true
}

output "application_base_url" {
  description = "Public application origin. Defaults to the ALB origin when public_base_url is unset."
  value       = local.public_origin
}

output "waf_web_acl_arn" {
  description = "WAF web ACL ARN when WAF is enabled."
  value       = try(module.waf[0].web_acl_arn, null)
}
