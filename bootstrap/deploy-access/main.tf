locals {
  common_tags = {
    project       = var.project
    env           = var.environment
    service       = "garage-flow-infra-kubernetes"
    owner         = var.owner
    "cost-center" = var.cost_center
  }

  deployers = merge(
    {
      platform = {
        role_name = "garage-flow-platform-deployer"
        state_key = "garage-flow-infra-kubernetes/shared/terraform.tfstate"
      }
      database = {
        role_name = "garage-flow-database-deployer"
        state_key = "garage-flow-infra-database/shared/terraform.tfstate"
      }
      auth-homologacao = {
        role_name = "garage-flow-auth-homologacao-deployer"
        state_key = "garage-flow-auth-lambda/homologacao/terraform.tfstate"
      }
    },
    var.enable_auth_production_deployer ? {
      auth-producao = {
        role_name = "garage-flow-auth-producao-deployer"
        state_key = "garage-flow-auth-lambda/producao/terraform.tfstate"
      }
    } : {},
  )
}

data "aws_iam_policy_document" "deployer_assume" {
  for_each = local.deployers

  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = [var.operator_role_arn]
    }
  }

  dynamic "statement" {
    for_each = var.github_oidc_provider_arn != "" && length(lookup(var.github_oidc_subjects, each.key, [])) > 0 ? [1] : []

    content {
      actions = ["sts:AssumeRoleWithWebIdentity"]

      principals {
        type        = "Federated"
        identifiers = [var.github_oidc_provider_arn]
      }

      condition {
        test     = "StringEquals"
        variable = "token.actions.githubusercontent.com:aud"
        values   = ["sts.amazonaws.com"]
      }

      condition {
        test     = "StringEquals"
        variable = "token.actions.githubusercontent.com:sub"
        values   = var.github_oidc_subjects[each.key]
      }
    }
  }
}

resource "aws_iam_role" "deployer" {
  for_each             = var.enable_deploy_access ? local.deployers : {}
  name                 = each.value.role_name
  assume_role_policy   = data.aws_iam_policy_document.deployer_assume[each.key].json
  description          = "Manual Terraform deployer for ${each.key}; service permissions are added only after reviewed plans"
  max_session_duration = 3600
  tags                 = merge(local.common_tags, { deploy-boundary = each.key })
}

data "aws_iam_policy_document" "state_access" {
  for_each = var.enable_deploy_access ? local.deployers : {}

  statement {
    sid       = "ReadWriteOwnStateObject"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:PutObject"]
    resources = ["arn:aws:s3:::${var.state_bucket_name}/${each.value.state_key}"]
  }

  statement {
    sid       = "LockOwnStateObject"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["arn:aws:s3:::${var.state_bucket_name}/${each.value.state_key}.tflock"]
  }

  statement {
    sid       = "LocateAndListStateBucket"
    effect    = "Allow"
    actions   = ["s3:GetBucketLocation", "s3:ListBucket"]
    resources = ["arn:aws:s3:::${var.state_bucket_name}"]
  }
}

resource "aws_iam_role_policy" "state_access" {
  for_each = var.enable_deploy_access ? local.deployers : {}
  name     = "garage-flow-${each.key}-state-access"
  role     = aws_iam_role.deployer[each.key].id
  policy   = data.aws_iam_policy_document.state_access[each.key].json
}

resource "aws_iam_role_policy" "platform_services" {
  count  = var.enable_deploy_access && var.enable_platform_provisioning ? 1 : 0
  name   = "garage-flow-platform-services-first-apply"
  role   = aws_iam_role.deployer["platform"].id
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/platform-services.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy" "platform_control" {
  count  = var.enable_deploy_access && var.enable_platform_provisioning ? 1 : 0
  name   = "garage-flow-platform-control-first-apply"
  role   = aws_iam_role.deployer["platform"].id
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/platform-control.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy" "database_services" {
  count  = var.enable_deploy_access && var.enable_database_provisioning ? 1 : 0
  name   = "garage-flow-database-services-first-apply"
  role   = aws_iam_role.deployer["database"].id
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/database-services.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy" "database_control" {
  count  = var.enable_deploy_access && var.enable_database_provisioning ? 1 : 0
  name   = "garage-flow-database-control-first-apply"
  role   = aws_iam_role.deployer["database"].id
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/database-control.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy" "database_bootstrap" {
  count  = var.enable_deploy_access && var.enable_database_bootstrap ? 1 : 0
  name   = "garage-flow-database-bootstrap-d3"
  role   = aws_iam_role.deployer["database"].id
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/database-bootstrap.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy" "auth_homologacao_services" {
  count  = var.enable_deploy_access && var.enable_auth_homologacao_provisioning ? 1 : 0
  name   = "garage-flow-auth-homologacao-services-first-apply"
  role   = aws_iam_role.deployer["auth-homologacao"].id
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/auth-homologacao-services.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_policy" "platform_gateway_p1" {
  count  = var.enable_deploy_access && var.enable_platform_gateway_p1 ? 1 : 0
  name   = "garage-flow-platform-gateway-p1"
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/platform-gateway-p1.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy_attachment" "platform_gateway_p1" {
  count      = var.enable_deploy_access && var.enable_platform_gateway_p1 ? 1 : 0
  role       = aws_iam_role.deployer["platform"].name
  policy_arn = aws_iam_policy.platform_gateway_p1[0].arn
}

resource "aws_iam_policy" "platform_ecr_push_w1" {
  count  = var.enable_deploy_access && var.enable_platform_ecr_push_w1 ? 1 : 0
  name   = "garage-flow-platform-ecr-push-w1"
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/platform-ecr-push-w1.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy_attachment" "platform_ecr_push_w1" {
  count      = var.enable_deploy_access && var.enable_platform_ecr_push_w1 ? 1 : 0
  role       = aws_iam_role.deployer["platform"].name
  policy_arn = aws_iam_policy.platform_ecr_push_w1[0].arn
}

resource "aws_iam_policy" "platform_workload_w2" {
  count  = var.enable_deploy_access && var.enable_platform_workload_w2 ? 1 : 0
  name   = "garage-flow-platform-workload-w2"
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/platform-workload-w2.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy_attachment" "platform_workload_w2" {
  count      = var.enable_deploy_access && var.enable_platform_workload_w2 ? 1 : 0
  role       = aws_iam_role.deployer["platform"].name
  policy_arn = aws_iam_policy.platform_workload_w2[0].arn
}

resource "aws_iam_policy" "platform_cluster_autoscaler_w3" {
  count  = var.enable_deploy_access && var.enable_platform_cluster_autoscaler_w3 ? 1 : 0
  name   = "garage-flow-platform-cluster-autoscaler-w3"
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/platform-cluster-autoscaler-w3.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy_attachment" "platform_cluster_autoscaler_w3" {
  count      = var.enable_deploy_access && var.enable_platform_cluster_autoscaler_w3 ? 1 : 0
  role       = aws_iam_role.deployer["platform"].name
  policy_arn = aws_iam_policy.platform_cluster_autoscaler_w3[0].arn
}

data "aws_iam_policy_document" "plan_assume" {
  count = var.enable_deploy_access && var.enable_plan_role && var.github_oidc_provider_arn != "" && length(var.plan_oidc_subjects) > 0 ? 1 : 0

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.github_oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = var.plan_oidc_subjects
    }
  }
}

data "aws_iam_policy_document" "plan_state_access" {
  count = length(data.aws_iam_policy_document.plan_assume)

  statement {
    sid       = "ReadStateObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = [for d in local.deployers : "arn:aws:s3:::${var.state_bucket_name}/${d.state_key}"]
  }

  statement {
    sid       = "LockStateObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = [for d in local.deployers : "arn:aws:s3:::${var.state_bucket_name}/${d.state_key}.tflock"]
  }

  statement {
    sid       = "LocateAndListStateBucket"
    effect    = "Allow"
    actions   = ["s3:GetBucketLocation", "s3:ListBucket"]
    resources = ["arn:aws:s3:::${var.state_bucket_name}"]
  }
}

resource "aws_iam_role" "plan" {
  count                = length(data.aws_iam_policy_document.plan_assume)
  name                 = "garage-flow-plan-readonly"
  assume_role_policy   = data.aws_iam_policy_document.plan_assume[0].json
  description          = "Read-only Terraform plan role for CI; no write access outside the state lock objects"
  max_session_duration = 3600
  tags                 = merge(local.common_tags, { deploy-boundary = "plan-readonly" })
}

resource "aws_iam_role_policy_attachment" "plan_readonly" {
  count      = length(aws_iam_role.plan)
  role       = aws_iam_role.plan[0].name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

resource "aws_iam_role_policy" "plan_state_access" {
  count  = length(aws_iam_role.plan)
  name   = "garage-flow-plan-state-access"
  role   = aws_iam_role.plan[0].id
  policy = data.aws_iam_policy_document.plan_state_access[0].json
}

resource "aws_iam_role_policy" "auth_homologacao_notifications" {
  count  = var.enable_deploy_access && var.enable_auth_homologacao_notifications ? 1 : 0
  name   = "garage-flow-auth-homologacao-notifications"
  role   = aws_iam_role.deployer["auth-homologacao"].id
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/auth-homologacao-notifications.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_policy" "platform_app_runner" {
  count  = var.enable_deploy_access && var.enable_platform_app_runner ? 1 : 0
  name   = "garage-flow-platform-app-runner"
  policy = jsonencode(jsondecode(templatefile("${path.module}/policies/platform-app-runner.json.tpl", { project_account_id = var.approved_project_account_id, aws_region = var.aws_region })))
}

resource "aws_iam_role_policy_attachment" "platform_app_runner" {
  count      = var.enable_deploy_access && var.enable_platform_app_runner ? 1 : 0
  role       = aws_iam_role.deployer["platform"].name
  policy_arn = aws_iam_policy.platform_app_runner[0].arn
}
