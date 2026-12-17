variable "name_prefix" {
  description = "Prefix used for log group names."
  type        = string
}

variable "services" {
  description = "Service map from the ECS stack."
  type        = any
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
