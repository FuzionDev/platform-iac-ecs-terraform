variable "aws_region" {
  description = "AWS region for this deployment."
  type        = string
}

variable "name" {
  description = "Application or platform name."
  type        = string
}

variable "environment" {
  description = "Environment name such as dev, staging, or prod."
  type        = string
}

variable "name_prefix_override" {
  description = "Optional exact resource name prefix. Use when adopting an existing stack whose names are not name-environment."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
}

variable "availability_zones" {
  description = "Availability zones to use. Leave empty to select from the region."
  type        = list(string)
  default     = []
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets."
  type        = list(string)
}

variable "active_public_subnet_count" {
  description = "Number of public subnets used by ALB and public ECS services. Leave null to use every public subnet."
  type        = number
  default     = null
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets."
  type        = list(string)
}

variable "existing_vpc_id" {
  description = "Existing VPC ID to use instead of creating a new VPC."
  type        = string
  default     = null
}

variable "existing_public_subnet_ids" {
  description = "Existing public subnet IDs to use when existing_vpc_id is set."
  type        = list(string)
  default     = []
}

variable "existing_private_subnet_ids" {
  description = "Existing private subnet IDs to use when existing_vpc_id is set."
  type        = list(string)
  default     = []
}

variable "enable_nat_gateway" {
  description = "Whether private subnets should route outbound traffic through NAT."
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "Whether to use a single shared NAT gateway."
  type        = bool
  default     = true
}

variable "services" {
  description = "Container services to deploy behind the shared ALB."
  type = map(object({
    container_port                     = number
    image_uri                          = optional(string)
    image_tag                          = optional(string)
    create_ecr_repository              = optional(bool, true)
    repository_name                    = optional(string)
    cpu                                = optional(number, 256)
    memory                             = optional(number, 512)
    desired_count                      = optional(number, 1)
    assign_public_ip                   = optional(bool, false)
    health_check_path                  = optional(string, "/")
    health_check_matcher               = optional(string, "200-399")
    health_check_unhealthy_threshold   = optional(number, 3)
    health_check_grace_period_seconds  = optional(number, 0)
    log_group_name                     = optional(string)
    target_group_name                  = optional(string)
    path_patterns                      = optional(list(string), [])
    host_headers                       = optional(list(string), [])
    url_rewrite                        = optional(object({ regex = string, replace = string }))
    listener_priority                  = optional(number)
    environment                        = optional(map(string), {})
    secrets                            = optional(map(string), {})
    command                            = optional(list(string))
    entry_point                        = optional(list(string))
    essential                          = optional(bool, true)
    enable_execute_command             = optional(bool, true)
    deployment_minimum_healthy_percent = optional(number, 50)
    deployment_maximum_percent         = optional(number, 200)
    task_policy_json                   = optional(string)
  }))
}

variable "default_image_tag" {
  description = "Default ECR image tag used by services that do not override image_tag."
  type        = string
  default     = "latest"
}

variable "default_service_name" {
  description = "Optional service name used as the ALB default action."
  type        = string
  default     = null
}

variable "certificate_arn" {
  description = "ACM certificate ARN for HTTPS. Leave null to create only HTTP."
  type        = string
  default     = null
}

variable "public_base_url" {
  description = "Public application origin exposed to users. Defaults to the ALB origin when unset."
  type        = string
  default     = null
}

variable "route53" {
  description = "Optional Route53 records for the shared ALB."
  type = object({
    enabled            = optional(bool, false)
    hosted_zone_id     = optional(string)
    alias_record_names = optional(list(string), [])
    cname_records      = optional(map(string), {})
  })
  default = {}
}

variable "http_redirect_to_https" {
  description = "Whether HTTP should redirect to HTTPS when a certificate is configured."
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 30
}

variable "enable_container_insights" {
  description = "Whether to enable ECS container insights."
  type        = bool
  default     = true
}

variable "ecr_force_delete" {
  description = "Whether ECR repositories can be deleted even when they contain images."
  type        = bool
  default     = false
}

variable "ecr_lifecycle_policy_max_images" {
  description = "Maximum number of images to retain per ECR repository. Set null to skip lifecycle policy management."
  type        = number
  default     = 10
}

variable "monthly_budget_limit" {
  description = "Optional monthly AWS cost budget in USD."
  type        = number
  default     = null
}

variable "operations_alert_email_addresses" {
  description = "Email addresses that receive budget and CloudWatch alarm notifications."
  type        = list(string)
  default     = []
}

variable "operations_name_prefix" {
  description = "Optional clean name prefix for non-runtime operations resources such as alarms, SNS topics, and budgets."
  type        = string
  default     = null
}

variable "github_deploy_enabled" {
  description = "Whether to create an IAM role for GitHub Actions application deployments."
  type        = bool
  default     = false
}

variable "github_deploy_create_oidc_provider" {
  description = "Whether this environment should create the shared GitHub Actions OIDC provider."
  type        = bool
  default     = false
}

variable "github_deploy_oidc_provider_arn" {
  description = "Existing GitHub Actions OIDC provider ARN. Leave null to use the default account ARN."
  type        = string
  default     = null
}

variable "github_deploy_oidc_thumbprints" {
  description = "Thumbprints for the GitHub Actions OIDC provider."
  type        = list(string)
  default     = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}

variable "github_deploy_repositories" {
  description = "GitHub repositories allowed to deploy the services, in owner/repo format."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for repo in var.github_deploy_repositories : can(regex("^[^/]+/[^/]+$", repo))])
    error_message = "GitHub repositories must be in owner/repo format."
  }
}

variable "github_deploy_branches" {
  description = "Optional Git branches allowed to deploy when workflows do not use a GitHub environment."
  type        = list(string)
  default     = []
}

variable "app_bucket_service_name" {
  description = "Optional service name that receives app bucket environment variables and S3 task-role permissions."
  type        = string
  default     = null
}

variable "app_bucket" {
  description = "Optional application S3 bucket for uploads, exports, or generated assets."
  type = object({
    enabled            = bool
    bucket_name        = optional(string)
    force_destroy      = optional(bool, false)
    kms_deletion_days  = optional(number, 7)
    versioning_enabled = optional(bool, true)
    lifecycle = optional(object({
      noncurrent_version_expiration_days     = optional(number, 30)
      abort_incomplete_multipart_upload_days = optional(number, 7)
    }), {})
  })
  default = {
    enabled = false
  }
}

variable "database_service_name" {
  description = "Optional service name that receives DB_HOST, DB_NAME, DB_PORT, and RDS-managed DB_USER/DB_PASSWORD secrets."
  type        = string
  default     = null
}

variable "database" {
  description = "Optional RDS database shared by services. multi_az, deletion_protection and skip_final_snapshot default to safe values when environment is prod and to cheap values otherwise."
  type = object({
    enabled                       = bool
    engine                        = optional(string, "postgres")
    engine_version                = optional(string)
    snapshot_identifier           = optional(string)
    db_name                       = optional(string, "app")
    username                      = optional(string, "app")
    instance_class                = optional(string, "db.t4g.micro")
    allocated_storage             = optional(number, 20)
    max_allocated_storage         = optional(number)
    storage_type                  = optional(string, "gp3")
    storage_encrypted             = optional(bool, true)
    port                          = optional(number, 5432)
    multi_az                      = optional(bool)
    publicly_accessible           = optional(bool, false)
    apply_immediately             = optional(bool, false)
    deletion_protection           = optional(bool)
    skip_final_snapshot           = optional(bool)
    final_snapshot_identifier     = optional(string)
    backup_retention_period       = optional(number, 7)
    create_credentials_secret     = optional(bool, true)
    manage_master_user_password   = optional(bool, false)
    master_user_secret_kms_key_id = optional(string)
    subnet_type                   = optional(string, "private")
    allowed_cidr_blocks           = optional(list(string), [])
  })
  default = {
    enabled = false
  }

  validation {
    condition     = contains(["private", "public"], try(var.database.subnet_type, "private"))
    error_message = "database.subnet_type must be either private or public."
  }
}

variable "waf" {
  description = "Optional AWS WAF on the ALB: rate limiting plus AWS managed rule groups."
  type = object({
    enabled    = bool
    rate_limit = optional(number, 2000)
    count_only = optional(bool, false)
  })
  default = {
    enabled = false
  }
}

variable "enable_flow_logs" {
  description = "Send VPC flow logs to CloudWatch Logs. Null means on in prod, off elsewhere."
  type        = bool
  default     = null
}

variable "flow_logs_retention_days" {
  description = "Days to keep VPC flow logs in CloudWatch."
  type        = number
  default     = 30
}

variable "ecr_image_tag_mutability" {
  description = "ECR tag mutability: MUTABLE or IMMUTABLE. Null means IMMUTABLE in prod, MUTABLE elsewhere."
  type        = string
  default     = null

  validation {
    condition     = var.ecr_image_tag_mutability == null || contains(["MUTABLE", "IMMUTABLE"], coalesce(var.ecr_image_tag_mutability, "MUTABLE"))
    error_message = "ecr_image_tag_mutability must be MUTABLE or IMMUTABLE."
  }
}
