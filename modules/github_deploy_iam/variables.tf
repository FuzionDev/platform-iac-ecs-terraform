variable "name_prefix" {
  description = "Prefix used for GitHub deploy IAM resources."
  type        = string
}

variable "aws_region" {
  description = "AWS region containing the ECS and ECR resources."
  type        = string
}

variable "environment" {
  description = "GitHub environment name trusted for deployments."
  type        = string
}

variable "enabled" {
  description = "Whether to create the GitHub deploy IAM role."
  type        = bool
  default     = false
}

variable "create_oidc_provider" {
  description = "Whether to create the GitHub Actions OIDC provider. Only one should exist per AWS account."
  type        = bool
  default     = false
}

variable "oidc_provider_arn" {
  description = "Existing GitHub Actions OIDC provider ARN. Leave null to use the default account ARN."
  type        = string
  default     = null
}

variable "oidc_thumbprints" {
  description = "Thumbprints for the GitHub Actions OIDC provider."
  type        = list(string)
  default     = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}

variable "repositories" {
  description = "GitHub repositories allowed to assume the role, in owner/repo format."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for repo in var.repositories : can(regex("^[^/]+/[^/]+$", repo))])
    error_message = "GitHub repositories must be in owner/repo format."
  }
}

variable "branches" {
  description = "Optional Git branches allowed to assume the role when the workflow does not use a GitHub environment."
  type        = list(string)
  default     = []
}

variable "cluster_arn" {
  description = "ECS cluster ARN that deploy workflows can describe."
  type        = string
}

variable "cluster_name" {
  description = "ECS cluster name that contains the deployed services."
  type        = string
}

variable "service_names" {
  description = "ECS service names keyed by logical service name."
  type        = map(string)
}

variable "ecr_repository_arns" {
  description = "ECR repository ARNs keyed by logical service name."
  type        = map(string)
}

variable "execution_role_arn" {
  description = "ECS task execution role ARN that deploy workflows can pass when registering task definitions."
  type        = string
}

variable "task_role_arns" {
  description = "ECS task role ARNs keyed by logical service name that deploy workflows can pass when registering task definitions."
  type        = map(string)
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
