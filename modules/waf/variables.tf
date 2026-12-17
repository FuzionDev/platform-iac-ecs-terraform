variable "name_prefix" {
  description = "Prefix used for WAF resource names."
  type        = string
}

variable "alb_arn" {
  description = "ARN of the ALB to protect."
  type        = string
}

variable "rate_limit" {
  description = "Maximum requests from one IP in a 5-minute window before it is blocked."
  type        = number
  default     = 2000
}

variable "count_only" {
  description = "Count matches instead of blocking. Useful for the first days after enabling."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to WAF resources."
  type        = map(string)
  default     = {}
}
