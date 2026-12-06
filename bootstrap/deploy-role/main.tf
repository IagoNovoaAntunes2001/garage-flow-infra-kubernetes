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
  bootstrap_state_keys = [
    "garage-flow-infra-kubernetes/bootstrap-deploy-role/terraform.tfstate",
    "garage-flow-infra-kubernetes/bootstrap-state-backend/terraform.tfstate",
    "garage-flow-infra-kubernetes/bootstrap-deploy-access/terraform.tfstate",
  ]
  state_bucket_arn      = "arn:aws:s3:::${var.state_bucket_name}"
  access_log_bucket_arn = "arn:aws:s3:::${var.state_bucket_name}-logs"
}

data "aws_iam_policy_document" "deployer_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = [var.operator_role_arn]
    }
  }
}

resource "aws_iam_role" "state_backend_deployer" {
  count                = var.enable_deploy_role ? 1 : 0
  name                 = "garage-flow-state-backend-deployer"
  assume_role_policy   = data.aws_iam_policy_document.deployer_assume.json
  description          = "Temporary bootstrap deployer for the Garage Flow Terraform state backend"
  max_session_duration = 3600
  tags                 = local.common_tags
}

data "aws_iam_policy_document" "state_backend_deployer" {
  count = var.enable_deploy_role ? 1 : 0

  statement {
    sid    = "CreateAndConfigureApprovedStateBuckets"
    effect = "Allow"
    actions = [
      "s3:CreateBucket",
      "s3:GetBucketAcl",
      "s3:GetAccelerateConfiguration",
      "s3:GetBucketCORS",
      "s3:GetBucketObjectLockConfiguration",
      "s3:GetReplicationConfiguration",
      "s3:GetBucketRequestPayment",
      "s3:GetBucketWebsite",
      "s3:GetBucketLocation",
      "s3:GetBucketLogging",
      "s3:GetBucketOwnershipControls",
      "s3:GetBucketPolicy",
      "s3:GetBucketPublicAccessBlock",
      "s3:GetBucketTagging",
      "s3:GetBucketVersioning",
      "s3:GetEncryptionConfiguration",
      "s3:GetLifecycleConfiguration",
      "s3:PutBucketLogging",
      "s3:PutBucketOwnershipControls",
      "s3:PutBucketPolicy",
      "s3:PutBucketPublicAccessBlock",
      "s3:PutBucketTagging",
      "s3:PutBucketVersioning",
      "s3:PutEncryptionConfiguration",
      "s3:PutLifecycleConfiguration",
    ]
    resources = [
      local.state_bucket_arn,
      local.access_log_bucket_arn,
    ]
  }

  statement {
    sid     = "ListApprovedStateBuckets"
    effect  = "Allow"
    actions = ["s3:ListBucket"]
    resources = [
      local.state_bucket_arn,
      local.access_log_bucket_arn,
    ]
  }

  statement {
    sid       = "ReadWriteBootstrapStateObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:PutObject"]
    resources = [for key in local.bootstrap_state_keys : "${local.state_bucket_arn}/${key}"]
  }

  statement {
    sid       = "LockBootstrapStateObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [for key in local.bootstrap_state_keys : "${local.state_bucket_arn}/${key}.tflock"]
  }
}

resource "aws_iam_role_policy" "state_backend_deployer" {
  count  = var.enable_deploy_role ? 1 : 0
  name   = "garage-flow-state-backend-bootstrap"
  role   = aws_iam_role.state_backend_deployer[0].id
  policy = data.aws_iam_policy_document.state_backend_deployer[0].json
}
