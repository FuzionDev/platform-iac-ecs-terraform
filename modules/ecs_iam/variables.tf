variable "name_prefix" {
  description = "Prefix used for IAM role names."
  type        = string
}

variable "services" {
  description = "Service map from the ECS stack."
  type        = any
}

variable "secret_arns" {
  description = "Secrets Manager ARNs the ECS execution role can read."
  type        = list(string)
  default     = []
}

variable "service_s3_bucket_arns" {
  description = "S3 bucket ARNs keyed by service name for task-role access."
  type        = map(string)
  default     = {}
}

variable "service_s3_kms_key_arns" {
  description = "S3 bucket KMS key ARNs keyed by service name for task-role access."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
