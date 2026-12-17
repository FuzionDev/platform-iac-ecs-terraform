locals {
  name_prefix                = coalesce(var.name_prefix_override, "${var.name}-${var.environment}")
  operations_name_prefix     = coalesce(var.operations_name_prefix, local.name_prefix)
  alerts_enabled             = length(var.operations_alert_email_addresses) > 0
  rds_instance_identifier    = "${local.name_prefix}-db"
  use_existing_network       = var.existing_vpc_id != null
  network_vpc_id             = local.use_existing_network ? var.existing_vpc_id : module.network[0].vpc_id
  network_public_subnet_ids  = local.use_existing_network ? var.existing_public_subnet_ids : module.network[0].public_subnet_ids
  network_private_subnet_ids = local.use_existing_network ? var.existing_private_subnet_ids : module.network[0].private_subnet_ids
  active_public_subnet_ids = var.active_public_subnet_count == null ? local.network_public_subnet_ids : slice(
    local.network_public_subnet_ids,
    0,
    min(var.active_public_subnet_count, length(local.network_public_subnet_ids))
  )
  database_subnet_ids        = try(var.database.subnet_type, "private") == "public" ? local.active_public_subnet_ids : local.network_private_subnet_ids
  route53_alias_record_names = var.route53.enabled ? toset(var.route53.alias_record_names) : toset([])
  route53_cname_records      = var.route53.enabled ? var.route53.cname_records : {}

  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = var.name
  })

  is_prod = var.environment == "prod"

  enable_flow_logs         = coalesce(var.enable_flow_logs, local.is_prod)
  ecr_image_tag_mutability = coalesce(var.ecr_image_tag_mutability, local.is_prod ? "IMMUTABLE" : "MUTABLE")

  # Safe database defaults in prod, cheap ones elsewhere; explicit values in tfvars always win.
  database_settings = merge(var.database, {
    multi_az            = coalesce(var.database.multi_az, local.is_prod)
    deletion_protection = coalesce(var.database.deletion_protection, local.is_prod)
    skip_final_snapshot = coalesce(var.database.skip_final_snapshot, !local.is_prod)
  })

  database_service_enabled        = var.database_service_name != null && contains(keys(var.services), var.database_service_name)
  app_bucket_service_enabled      = var.app_bucket_service_name != null && contains(keys(var.services), var.app_bucket_service_name)
  database_managed_secret_enabled = var.database.enabled && local.database_service_enabled && try(var.database.manage_master_user_password, false)
  database_managed_secret_arn     = module.database.credentials_secret_arn
  database_managed_secret_keys    = local.database_managed_secret_enabled ? toset(["${var.database_service_name}/DB_PASSWORD", "${var.database_service_name}/DB_USER"]) : toset([])
  database_secret_refs = local.database_managed_secret_enabled ? tomap({
    (var.database_service_name) = tomap({
      DB_PASSWORD = "${local.database_managed_secret_arn}:password::"
      DB_USER     = "${local.database_managed_secret_arn}:username::"
    })
  }) : tomap({})

  service_secret_refs = {
    for service_name, service in var.services :
    service_name => merge(service.secrets, lookup(local.database_secret_refs, service_name, tomap({})))
  }

  external_secret_refs = flatten([
    for service_name, secret_refs in local.service_secret_refs : [
      for env_name, secret_ref in secret_refs : {
        key          = "${service_name}/${env_name}"
        service_name = service_name
        env_name     = env_name
        secret_ref   = secret_ref
      }
    ]
  ])

  configured_external_secret_refs = flatten([
    for service_name, service in var.services : [
      for env_name, secret_ref in service.secrets : {
        key          = "${service_name}/${env_name}"
        service_name = service_name
        env_name     = env_name
        secret_ref   = secret_ref
      }
    ]
  ])

  named_external_secret_refs = {
    for item in local.configured_external_secret_refs : item.key => trimprefix(item.secret_ref, "secret-name:")
    if !contains(local.database_managed_secret_keys, item.key) && startswith(item.secret_ref, "secret-name:")
  }

  external_container_secrets = {
    for service_name, secret_refs in local.service_secret_refs :
    service_name => [
      for env_name in sort(keys(secret_refs)) : {
        name = env_name
        valueFrom = contains(local.database_managed_secret_keys, "${service_name}/${env_name}") ? secret_refs[env_name] : contains(keys(local.named_external_secret_refs), "${service_name}/${env_name}") ? (
          data.aws_secretsmanager_secret.external["${service_name}/${env_name}"].arn
        ) : secret_refs[env_name]
      }
    ]
  }

  container_secrets = local.external_container_secrets

  external_secret_arns = [
    for item in local.configured_external_secret_refs : startswith(item.secret_ref, "secret-name:") ? (
      data.aws_secretsmanager_secret.external[item.key].arn
    ) : replace(item.secret_ref, "/:[^:]+::$/", "*")
    if !contains(local.database_managed_secret_keys, item.key)
  ]
  database_secret_arns = local.database_managed_secret_enabled ? [replace(local.database_managed_secret_arn, "/:[^:]+::$/", "*")] : []
  task_secret_arns     = concat(local.external_secret_arns, local.database_secret_arns)

  service_image_uris = {
    for service_name, service in var.services :
    service_name => service.image_uri != null ? service.image_uri : "${module.ecr.repository_urls[service_name]}:${coalesce(service.image_tag, var.default_image_tag)}"
  }

  default_target_group_arn = var.default_service_name == null ? null : module.target_groups.target_group_arns[var.default_service_name]

  alb_scheme    = var.certificate_arn == null ? "http" : "https"
  alb_origin    = "${local.alb_scheme}://${module.alb.dns_name}"
  public_origin = var.public_base_url == null ? local.alb_origin : trimsuffix(var.public_base_url, "/")

  service_runtime_defaults = {
    for service_name, service in var.services :
    service_name => merge(
      service_name == var.app_bucket_service_name && var.app_bucket.enabled ? {
        S3_BUCKET = module.app_bucket.bucket_name
        S3_REGION = var.aws_region
      } : {},
      service_name == var.database_service_name && var.database.enabled ? {
        DB_HOST = split(":", module.database.endpoint)[0]
        DB_NAME = var.database.db_name
        DB_PORT = tostring(var.database.port)
      } : {}
    )
  }

  service_s3_bucket_arns = var.app_bucket.enabled && local.app_bucket_service_enabled ? {
    (var.app_bucket_service_name) = module.app_bucket.bucket_arn
  } : {}

  service_s3_kms_key_arns = var.app_bucket.enabled && local.app_bucket_service_enabled ? {
    (var.app_bucket_service_name) = module.app_bucket.kms_key_arn
  } : {}

  services_for_tasks = {
    for service_name, service in var.services :
    service_name => merge(service, {
      environment = merge(local.service_runtime_defaults[service_name], service.environment)
    })
  }
}

data "aws_secretsmanager_secret" "external" {
  for_each = local.named_external_secret_refs

  name = each.value
}

module "network" {
  count = local.use_existing_network ? 0 : 1

  source = "../../modules/network"

  name_prefix              = local.name_prefix
  vpc_cidr                 = var.vpc_cidr
  availability_zones       = var.availability_zones
  public_subnet_cidrs      = var.public_subnet_cidrs
  private_subnet_cidrs     = var.private_subnet_cidrs
  enable_nat_gateway       = var.enable_nat_gateway
  single_nat_gateway       = var.single_nat_gateway
  enable_flow_logs         = local.enable_flow_logs
  flow_logs_retention_days = var.flow_logs_retention_days
  tags                     = local.common_tags
}

module "ecr" {
  source = "../../modules/ecr_repositories"

  name_prefix                 = local.name_prefix
  services                    = var.services
  ecr_force_delete            = var.ecr_force_delete
  lifecycle_policy_max_images = var.ecr_lifecycle_policy_max_images
  image_tag_mutability        = local.ecr_image_tag_mutability
  tags                        = local.common_tags
}

module "cluster" {
  source = "../../modules/ecs_cluster"

  name_prefix               = local.name_prefix
  enable_container_insights = var.enable_container_insights
  tags                      = local.common_tags
}

module "logs" {
  source = "../../modules/log_groups"

  name_prefix        = local.name_prefix
  services           = var.services
  log_retention_days = var.log_retention_days
  tags               = local.common_tags
}

module "app_bucket" {
  source = "../../modules/s3_bucket"

  name_prefix = local.name_prefix
  bucket      = var.app_bucket
  tags        = local.common_tags
}

module "iam" {
  source = "../../modules/ecs_iam"

  name_prefix             = local.name_prefix
  services                = var.services
  secret_arns             = local.task_secret_arns
  service_s3_bucket_arns  = local.service_s3_bucket_arns
  service_s3_kms_key_arns = local.service_s3_kms_key_arns
  tags                    = local.common_tags
}

module "target_groups" {
  source = "../../modules/target_groups"

  name_prefix = local.name_prefix
  services    = var.services
  vpc_id      = local.network_vpc_id
  tags        = local.common_tags
}

module "alb" {
  source = "../../modules/alb"

  name_prefix               = local.name_prefix
  vpc_id                    = local.network_vpc_id
  public_subnet_ids         = local.active_public_subnet_ids
  certificate_arn           = var.certificate_arn
  http_redirect_to_https    = var.http_redirect_to_https
  default_target_group_arn  = local.default_target_group_arn
  default_fixed_status_code = "404"
  default_fixed_message     = "No default service configured"
  tags                      = local.common_tags
}

module "waf" {
  source = "../../modules/waf"
  count  = var.waf.enabled ? 1 : 0

  name_prefix = local.name_prefix
  alb_arn     = module.alb.arn
  rate_limit  = var.waf.rate_limit
  count_only  = var.waf.count_only
  tags        = local.common_tags
}

module "services" {
  source = "../../modules/ecs_services"

  name_prefix                 = local.name_prefix
  aws_region                  = var.aws_region
  services                    = local.services_for_tasks
  service_image_uris          = local.service_image_uris
  container_secrets           = local.container_secrets
  log_group_names             = module.logs.log_group_names
  cluster_id                  = module.cluster.cluster_id
  execution_role_arn          = module.iam.execution_role_arn
  task_role_arns              = module.iam.task_role_arns
  target_group_arns           = module.target_groups.target_group_arns
  http_listener_arn           = module.alb.http_listener_arn
  https_listener_arn          = module.alb.https_listener_arn
  create_http_listener_rules  = !(var.certificate_arn != null && var.http_redirect_to_https)
  create_https_listener_rules = var.certificate_arn != null
  vpc_id                      = local.network_vpc_id
  alb_security_group_id       = module.alb.security_group_id
  public_subnet_ids           = local.active_public_subnet_ids
  private_subnet_ids          = local.network_private_subnet_ids
  tags                        = local.common_tags
}

module "github_deploy_iam" {
  source = "../../modules/github_deploy_iam"

  name_prefix          = local.name_prefix
  aws_region           = var.aws_region
  environment          = var.environment
  enabled              = var.github_deploy_enabled
  create_oidc_provider = var.github_deploy_create_oidc_provider
  oidc_provider_arn    = var.github_deploy_oidc_provider_arn
  oidc_thumbprints     = var.github_deploy_oidc_thumbprints
  repositories         = var.github_deploy_repositories
  branches             = var.github_deploy_branches
  cluster_arn          = module.cluster.cluster_arn
  cluster_name         = module.cluster.cluster_name
  service_names        = module.services.service_names
  ecr_repository_arns  = module.ecr.repository_arns
  execution_role_arn   = module.iam.execution_role_arn
  task_role_arns       = module.iam.task_role_arns
  tags                 = local.common_tags
}

module "database" {
  source = "../../modules/rds_database"

  name_prefix               = local.name_prefix
  database                  = local.database_settings
  subnet_ids                = local.database_subnet_ids
  service_security_group_id = module.services.service_security_group_id
  vpc_id                    = local.network_vpc_id
  tags                      = local.common_tags
}

resource "aws_route53_record" "alb_alias" {
  for_each = local.route53_alias_record_names

  zone_id         = var.route53.hosted_zone_id
  name            = each.value
  type            = "A"
  allow_overwrite = true

  alias {
    name                   = module.alb.dns_name
    zone_id                = module.alb.zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "cname" {
  for_each = local.route53_cname_records

  zone_id         = var.route53.hosted_zone_id
  name            = each.key
  type            = "CNAME"
  ttl             = 300
  records         = [each.value]
  allow_overwrite = true
}

resource "aws_sns_topic" "alerts" {
  count = local.alerts_enabled ? 1 : 0

  name = "${local.operations_name_prefix}-alerts"

  tags = merge(local.common_tags, {
    Name = "${local.operations_name_prefix}-alerts"
  })
}

resource "aws_sns_topic_subscription" "alerts_email" {
  for_each = local.alerts_enabled ? toset(var.operations_alert_email_addresses) : toset([])

  topic_arn = aws_sns_topic.alerts[0].arn
  protocol  = "email"
  endpoint  = each.value
}

resource "aws_budgets_budget" "monthly" {
  count = var.monthly_budget_limit == null ? 0 : 1

  name         = "${local.operations_name_prefix}-monthly-cost"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_budget_limit)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  dynamic "notification" {
    for_each = local.alerts_enabled ? [1] : []

    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = 80
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = var.operations_alert_email_addresses
    }
  }

  dynamic "notification" {
    for_each = local.alerts_enabled ? [1] : []

    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = 100
      threshold_type             = "PERCENTAGE"
      notification_type          = "FORECASTED"
      subscriber_email_addresses = var.operations_alert_email_addresses
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "ecs_cpu_high" {
  for_each = local.alerts_enabled ? var.services : {}

  alarm_name          = "${local.operations_name_prefix}-${each.key}-ecs-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts[0].arn]
  ok_actions          = [aws_sns_topic.alerts[0].arn]

  dimensions = {
    ClusterName = module.cluster.cluster_name
    ServiceName = module.services.service_names[each.key]
  }

  tags = merge(local.common_tags, {
    Service = each.key
  })
}

resource "aws_cloudwatch_metric_alarm" "rds_cpu_high" {
  count = var.database.enabled && local.alerts_enabled ? 1 : 0

  alarm_name          = "${local.operations_name_prefix}-rds-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts[0].arn]
  ok_actions          = [aws_sns_topic.alerts[0].arn]

  dimensions = {
    DBInstanceIdentifier = local.rds_instance_identifier
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "rds_free_storage_low" {
  count = var.database.enabled && local.alerts_enabled ? 1 : 0

  alarm_name          = "${local.operations_name_prefix}-rds-free-storage-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  metric_name         = "FreeStorageSpace"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 5368709120
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts[0].arn]
  ok_actions          = [aws_sns_topic.alerts[0].arn]

  dimensions = {
    DBInstanceIdentifier = local.rds_instance_identifier
  }

  tags = local.common_tags
}

resource "aws_cloudwatch_metric_alarm" "alb_5xx_high" {
  count = local.alerts_enabled ? 1 : 0

  alarm_name          = "${local.operations_name_prefix}-alb-5xx-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_ELB_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.alerts[0].arn]
  ok_actions          = [aws_sns_topic.alerts[0].arn]

  dimensions = {
    LoadBalancer = module.alb.arn_suffix
  }

  tags = local.common_tags
}
