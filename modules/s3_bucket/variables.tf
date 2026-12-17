variable "name_prefix" {
  description = "Prefix used for S3 bucket names."
  type        = string
}

variable "bucket" {
  description = "Application S3 bucket configuration."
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
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
