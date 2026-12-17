variable "name_prefix" {
  description = "Prefix used for ECS cluster names."
  type        = string
}

variable "enable_container_insights" {
  description = "Whether to enable ECS container insights."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
