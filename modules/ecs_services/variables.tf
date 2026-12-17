variable "name_prefix" {
  description = "Prefix used for ECS service resource names."
  type        = string
}

variable "aws_region" {
  description = "AWS region."
  type        = string
}

variable "services" {
  description = "Service map from the ECS stack."
  type        = any
}

variable "service_image_uris" {
  description = "Container image URI keyed by service name."
  type        = map(string)
}

variable "container_secrets" {
  description = "Container secret definitions keyed by service name."
  type        = any
  default     = {}
}

variable "log_group_names" {
  description = "CloudWatch log group names keyed by service name."
  type        = map(string)
}

variable "cluster_id" {
  description = "ECS cluster ID."
  type        = string
}

variable "execution_role_arn" {
  description = "ECS task execution role ARN."
  type        = string
}

variable "task_role_arns" {
  description = "Task role ARNs keyed by service name."
  type        = map(string)
}

variable "target_group_arns" {
  description = "Target group ARNs keyed by service name."
  type        = map(string)
}

variable "http_listener_arn" {
  description = "HTTP listener ARN."
  type        = string
}

variable "https_listener_arn" {
  description = "HTTPS listener ARN when enabled."
  type        = string
  default     = null
}

variable "create_http_listener_rules" {
  description = "Whether to create HTTP listener rules."
  type        = bool
  default     = true
}

variable "create_https_listener_rules" {
  description = "Whether to create HTTPS listener rules."
  type        = bool
  default     = false
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "alb_security_group_id" {
  description = "Security group ID of the ALB."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs."
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Private subnet IDs."
  type        = list(string)
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
