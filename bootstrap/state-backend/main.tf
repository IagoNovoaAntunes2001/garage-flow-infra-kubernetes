locals {
  common_tags = merge(
    {
      project = var.project
      env     = var.environment
      service = var.service
    },
    var.owner != "" ? { owner = var.owner } : {},
    var.cost_center != "" ? { "cost-center" = var.cost_center } : {},
  )
  access_log_bucket_name = "${var.state_bucket_name}-logs"
}

resource "aws_s3_bucket" "state" {
  count         = var.enable_state_backend ? 1 : 0
  bucket        = var.state_bucket_name
  force_destroy = false
  tags          = local.common_tags

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_ownership_controls" "state" {
  count  = var.enable_state_backend ? 1 : 0
  bucket = aws_s3_bucket.state[0].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_versioning" "state" {
  count  = var.enable_state_backend ? 1 : 0
  bucket = aws_s3_bucket.state[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  count  = var.enable_state_backend ? 1 : 0
  bucket = aws_s3_bucket.state[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.state_kms_key_arn == "" ? "AES256" : "aws:kms"
      kms_master_key_id = var.state_kms_key_arn == "" ? null : var.state_kms_key_arn
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  count                   = var.enable_state_backend ? 1 : 0
  bucket                  = aws_s3_bucket.state[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

data "aws_iam_policy_document" "state_tls" {
  count = var.enable_state_backend ? 1 : 0

  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.state[0].arn,
      "${aws_s3_bucket.state[0].arn}/*",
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

resource "aws_s3_bucket_policy" "state" {
  count      = var.enable_state_backend ? 1 : 0
  bucket     = aws_s3_bucket.state[0].id
  policy     = data.aws_iam_policy_document.state_tls[0].json
  depends_on = [aws_s3_bucket_public_access_block.state]
}

resource "aws_s3_bucket_lifecycle_configuration" "state" {
  count  = var.enable_state_backend ? 1 : 0
  bucket = aws_s3_bucket.state[0].id

  rule {
    id     = "abort-incomplete-multipart-uploads"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

resource "aws_s3_bucket" "state_access_logs" {
  count         = var.enable_state_backend && var.enable_state_access_logs ? 1 : 0
  bucket        = local.access_log_bucket_name
  force_destroy = false
  tags          = local.common_tags

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_ownership_controls" "state_access_logs" {
  count  = var.enable_state_backend && var.enable_state_access_logs ? 1 : 0
  bucket = aws_s3_bucket.state_access_logs[0].id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state_access_logs" {
  count  = var.enable_state_backend && var.enable_state_access_logs ? 1 : 0
  bucket = aws_s3_bucket.state_access_logs[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state_access_logs" {
  count                   = var.enable_state_backend && var.enable_state_access_logs ? 1 : 0
  bucket                  = aws_s3_bucket.state_access_logs[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

data "aws_iam_policy_document" "state_access_logs" {
  count = var.enable_state_backend && var.enable_state_access_logs ? 1 : 0

  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      aws_s3_bucket.state_access_logs[0].arn,
      "${aws_s3_bucket.state_access_logs[0].arn}/*",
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

  statement {
    sid       = "AllowStateAccessLogDelivery"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.state_access_logs[0].arn}/state-access/*"]

    principals {
      type        = "Service"
      identifiers = ["logging.s3.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.approved_project_account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = [aws_s3_bucket.state[0].arn]
    }
  }
}

resource "aws_s3_bucket_policy" "state_access_logs" {
  count      = var.enable_state_backend && var.enable_state_access_logs ? 1 : 0
  bucket     = aws_s3_bucket.state_access_logs[0].id
  policy     = data.aws_iam_policy_document.state_access_logs[0].json
  depends_on = [aws_s3_bucket_public_access_block.state_access_logs]
}

resource "aws_s3_bucket_lifecycle_configuration" "state_access_logs" {
  count  = var.enable_state_backend && var.enable_state_access_logs ? 1 : 0
  bucket = aws_s3_bucket.state_access_logs[0].id

  rule {
    id     = "expire-state-access-logs"
    status = "Enabled"

    filter {}

    expiration {
      days = var.access_log_retention_days
    }
  }

  rule {
    id     = "abort-incomplete-multipart-uploads"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}

resource "aws_s3_bucket_logging" "state" {
  count         = var.enable_state_backend && var.enable_state_access_logs ? 1 : 0
  bucket        = aws_s3_bucket.state[0].id
  target_bucket = aws_s3_bucket.state_access_logs[0].id
  target_prefix = "state-access/"

  depends_on = [aws_s3_bucket_policy.state_access_logs]
}
