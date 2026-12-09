locals {
  deploy_runner_enabled = var.enable_platform && var.enable_app_deploy_runner
  deploy_runner_name    = "${var.project}-shared-app-deploy"
}

resource "aws_s3_bucket" "deploy_artifacts" {
  count  = local.deploy_runner_enabled ? 1 : 0
  bucket = "${var.project}-deploy-artifacts-${var.approved_project_account_id}-${var.aws_region}"
}

resource "aws_s3_bucket_public_access_block" "deploy_artifacts" {
  count                   = local.deploy_runner_enabled ? 1 : 0
  bucket                  = aws_s3_bucket.deploy_artifacts[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "deploy_artifacts" {
  count  = local.deploy_runner_enabled ? 1 : 0
  bucket = aws_s3_bucket.deploy_artifacts[0].id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "deploy_artifacts" {
  count  = local.deploy_runner_enabled ? 1 : 0
  bucket = aws_s3_bucket.deploy_artifacts[0].id
  rule {
    id     = "expire-deploy-bundles"
    status = "Enabled"
    filter {}
    expiration {
      days = 7
    }
  }
}

data "aws_iam_policy_document" "deploy_artifacts_tls" {
  count = local.deploy_runner_enabled ? 1 : 0
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.deploy_artifacts[0].arn, "${aws_s3_bucket.deploy_artifacts[0].arn}/*"]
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

resource "aws_s3_bucket_policy" "deploy_artifacts" {
  count  = local.deploy_runner_enabled ? 1 : 0
  bucket = aws_s3_bucket.deploy_artifacts[0].id
  policy = data.aws_iam_policy_document.deploy_artifacts_tls[0].json
}

resource "aws_security_group" "deploy_runner" {
  count       = local.deploy_runner_enabled ? 1 : 0
  name        = local.deploy_runner_name
  description = "CodeBuild application deploy runner"
  vpc_id      = module.vpc[0].vpc_id
}

resource "aws_vpc_security_group_egress_rule" "deploy_runner_https" {
  count             = local.deploy_runner_enabled ? 1 : 0
  security_group_id = aws_security_group.deploy_runner[0].id
  description       = "HTTPS to EKS endpoint, AWS APIs and tool downloads via NAT"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "cluster_from_deploy_runner" {
  count                        = local.deploy_runner_enabled ? 1 : 0
  security_group_id            = module.eks[0].cluster_security_group_id
  description                  = "Application deploy runner to EKS private endpoint"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.deploy_runner[0].id
}

resource "aws_vpc_security_group_ingress_rule" "cluster_primary_from_deploy_runner" {
  count                        = local.deploy_runner_enabled ? 1 : 0
  security_group_id            = module.eks[0].cluster_primary_security_group_id
  description                  = "Application deploy runner to EKS private endpoint"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.deploy_runner[0].id
}

data "aws_iam_policy_document" "deploy_runner_assume" {
  count = local.deploy_runner_enabled ? 1 : 0
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["codebuild.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.approved_project_account_id]
    }
  }
}

resource "aws_iam_role" "deploy_runner" {
  count              = local.deploy_runner_enabled ? 1 : 0
  name               = local.deploy_runner_name
  assume_role_policy = data.aws_iam_policy_document.deploy_runner_assume[0].json
}

data "aws_iam_policy_document" "deploy_runner" {
  count = local.deploy_runner_enabled ? 1 : 0

  statement {
    sid       = "WriteBuildLogs"
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.deploy_runner[0].arn}:*"]
  }

  statement {
    sid       = "ReadDeployBundle"
    actions   = ["s3:GetObject", "s3:GetObjectVersion"]
    resources = ["${aws_s3_bucket.deploy_artifacts[0].arn}/*"]
  }

  statement {
    sid       = "DescribeClusterAndDatabase"
    actions   = ["eks:DescribeCluster", "rds:DescribeDBInstances"]
    resources = [module.eks[0].cluster_arn, "arn:aws:rds:${var.aws_region}:${var.approved_project_account_id}:db:${var.project}-shared-postgres"]
  }

  statement {
    sid       = "AttachToVpcSubnets"
    actions   = ["ec2:CreateNetworkInterfacePermission"]
    resources = ["arn:aws:ec2:${var.aws_region}:${var.approved_project_account_id}:network-interface/*"]
    condition {
      test     = "StringEquals"
      variable = "ec2:AuthorizedService"
      values   = ["codebuild.amazonaws.com"]
    }
  }

  statement {
    sid = "ManageVpcNetworkInterfaces"
    actions = [
      "ec2:CreateNetworkInterface",
      "ec2:DescribeDhcpOptions",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DeleteNetworkInterface",
      "ec2:DescribeSubnets",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeVpcs",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "deploy_runner" {
  count  = local.deploy_runner_enabled ? 1 : 0
  name   = "deploy-runner"
  role   = aws_iam_role.deploy_runner[0].id
  policy = data.aws_iam_policy_document.deploy_runner[0].json
}

resource "aws_cloudwatch_log_group" "deploy_runner" {
  count             = local.deploy_runner_enabled ? 1 : 0
  name              = "/aws/codebuild/${local.deploy_runner_name}"
  retention_in_days = 14
}

resource "aws_eks_access_entry" "deploy_runner" {
  count         = local.deploy_runner_enabled ? 1 : 0
  cluster_name  = module.eks[0].cluster_name
  principal_arn = aws_iam_role.deploy_runner[0].arn
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "deploy_runner" {
  count         = local.deploy_runner_enabled ? 1 : 0
  cluster_name  = module.eks[0].cluster_name
  principal_arn = aws_eks_access_entry.deploy_runner[0].principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"
  access_scope {
    type       = "namespace"
    namespaces = var.app_deploy_namespaces
  }
}

resource "aws_codebuild_project" "deploy_runner" {
  count         = local.deploy_runner_enabled ? 1 : 0
  name          = local.deploy_runner_name
  description   = "Applies application manifests to EKS from inside the VPC"
  service_role  = aws_iam_role.deploy_runner[0].arn
  build_timeout = 20

  artifacts {
    type = "NO_ARTIFACTS"
  }

  environment {
    compute_type = "BUILD_GENERAL1_SMALL"
    image        = "aws/codebuild/standard:7.0"
    type         = "LINUX_CONTAINER"
  }

  source {
    type      = "S3"
    location  = "${aws_s3_bucket.deploy_artifacts[0].bucket}/bundles/"
    buildspec = "scripts/buildspec-deploy.yml"
  }

  vpc_config {
    vpc_id             = module.vpc[0].vpc_id
    subnets            = module.vpc[0].private_subnets
    security_group_ids = [aws_security_group.deploy_runner[0].id]
  }

  logs_config {
    cloudwatch_logs {
      group_name = aws_cloudwatch_log_group.deploy_runner[0].name
    }
  }
}
