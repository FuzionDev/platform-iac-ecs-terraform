data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  bucket_name = coalesce(
    var.bucket.bucket_name,
    lower("${var.name_prefix}-app-${data.aws_caller_identity.current.account_id}-${data.aws_region.current.region}")
  )
}

resource "aws_s3_bucket" "this" {
  count = var.bucket.enabled ? 1 : 0

  bucket        = local.bucket_name
  force_destroy = var.bucket.force_destroy

  tags = merge(var.tags, {
    Name = local.bucket_name
  })
}

resource "aws_kms_key" "this" {
  count = var.bucket.enabled ? 1 : 0

  description             = "S3 encryption key for ${local.bucket_name}"
  deletion_window_in_days = var.bucket.kms_deletion_days
  enable_key_rotation     = true

  tags = merge(var.tags, {
    Name = "${local.bucket_name}-kms"
  })
}

resource "aws_kms_alias" "this" {
  count = var.bucket.enabled ? 1 : 0

  name          = "alias/${var.name_prefix}-app-s3"
  target_key_id = aws_kms_key.this[0].key_id
}

resource "aws_s3_bucket_public_access_block" "this" {
  count = var.bucket.enabled ? 1 : 0

  bucket                  = aws_s3_bucket.this[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "this" {
  count = var.bucket.enabled ? 1 : 0

  bucket = aws_s3_bucket.this[0].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  count = var.bucket.enabled ? 1 : 0

  bucket = aws_s3_bucket.this[0].id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.this[0].arn
      sse_algorithm     = "aws:kms"
    }

    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_versioning" "this" {
  count = var.bucket.enabled ? 1 : 0

  bucket = aws_s3_bucket.this[0].id

  versioning_configuration {
    status = var.bucket.versioning_enabled ? "Enabled" : "Suspended"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  count = var.bucket.enabled ? 1 : 0

  bucket = aws_s3_bucket.this[0].id

  rule {
    id     = "abort-incomplete-multipart-uploads"
    status = "Enabled"

    filter {
      prefix = ""
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = var.bucket.lifecycle.abort_incomplete_multipart_upload_days
    }
  }

  rule {
    id     = "expire-noncurrent-versions"
    status = var.bucket.versioning_enabled ? "Enabled" : "Disabled"

    filter {
      prefix = ""
    }

    noncurrent_version_expiration {
      noncurrent_days = var.bucket.lifecycle.noncurrent_version_expiration_days
    }
  }
}

data "aws_iam_policy_document" "secure_transport" {
  count = var.bucket.enabled ? 1 : 0

  statement {
    sid    = "DenyInsecureTransport"
    effect = "Deny"

    actions = ["s3:*"]

    resources = [
      aws_s3_bucket.this[0].arn,
      "${aws_s3_bucket.this[0].arn}/*",
    ]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "secure_transport" {
  count = var.bucket.enabled ? 1 : 0

  bucket = aws_s3_bucket.this[0].id
  policy = data.aws_iam_policy_document.secure_transport[0].json
}
