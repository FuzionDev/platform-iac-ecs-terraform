output "bucket_name" {
  description = "S3 bucket name when enabled."
  value       = try(aws_s3_bucket.this[0].bucket, null)
}

output "bucket_arn" {
  description = "S3 bucket ARN when enabled."
  value       = try(aws_s3_bucket.this[0].arn, null)
}

output "kms_key_arn" {
  description = "KMS key ARN used for bucket encryption when enabled."
  value       = try(aws_kms_key.this[0].arn, null)
}
