variable "name_prefix" {
  description = "Prefix used for ALB resource names."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for the ALB."
  type        = list(string)
}

variable "certificate_arn" {
  description = "ACM certificate ARN for HTTPS."
  type        = string
  default     = null
}

variable "http_redirect_to_https" {
  description = "Whether HTTP should redirect to HTTPS when a certificate is configured."
  type        = bool
  default     = true
}

variable "default_target_group_arn" {
  description = "Optional default target group ARN."
  type        = string
  default     = null
}

variable "default_fixed_status_code" {
  description = "Status code returned when no default target group is configured."
  type        = string
  default     = "404"
}

variable "default_fixed_message" {
  description = "Message returned when no default target group is configured."
  type        = string
  default     = "No default target configured"
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
