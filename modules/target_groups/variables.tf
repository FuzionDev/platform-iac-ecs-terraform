variable "name_prefix" {
  description = "Prefix used for target group names."
  type        = string
}

variable "services" {
  description = "Service map from the ECS stack."
  type        = any
}

variable "vpc_id" {
  description = "VPC ID for target groups."
  type        = string
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
