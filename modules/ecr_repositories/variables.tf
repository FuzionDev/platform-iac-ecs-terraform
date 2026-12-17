variable "name_prefix" {
  description = "Prefix used for ECR repository names."
  type        = string
}

variable "services" {
  description = "Service map from the ECS stack."
  type        = any
}

variable "ecr_force_delete" {
  description = "Whether ECR repositories can be deleted even when they contain images."
  type        = bool
  default     = false
}

variable "lifecycle_policy_max_images" {
  description = "Maximum number of images to retain per ECR repository. Set null to skip lifecycle policy management."
  type        = number
  default     = 10
}

variable "image_tag_mutability" {
  description = "Tag mutability for the repositories: MUTABLE or IMMUTABLE."
  type        = string
  default     = "MUTABLE"
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
