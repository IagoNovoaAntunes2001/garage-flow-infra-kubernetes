data "aws_iam_policy_document" "homologacao_application_assume" {
  count = var.enable_platform && var.enable_homologacao_workload_identity ? 1 : 0

  statement {
    sid     = "AllowEksPodIdentityAssume"
    effect  = "Allow"
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "homologacao_application" {
  count              = var.enable_platform && var.enable_homologacao_workload_identity ? 1 : 0
  name               = "${var.project}-homologacao-application"
  assume_role_policy = data.aws_iam_policy_document.homologacao_application_assume[0].json
  description        = "Pod Identity role for the Garage Flow homologacao application"
  tags               = merge(local.common_tags, { env = "homologacao" })
}

data "aws_iam_policy_document" "homologacao_application_secrets" {
  count = var.enable_platform && var.enable_homologacao_workload_identity ? 1 : 0

  statement {
    sid       = "ReadApprovedHomologacaoRuntimeSecrets"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = var.homologacao_application_secret_arns
  }
}

resource "aws_iam_role_policy" "homologacao_application_secrets" {
  count  = var.enable_platform && var.enable_homologacao_workload_identity ? 1 : 0
  name   = "garage-flow-homologacao-application-secrets"
  role   = aws_iam_role.homologacao_application[0].id
  policy = data.aws_iam_policy_document.homologacao_application_secrets[0].json
}

resource "aws_eks_pod_identity_association" "homologacao_application" {
  count           = var.enable_platform && var.enable_homologacao_workload_identity ? 1 : 0
  cluster_name    = module.eks[0].cluster_name
  namespace       = "homologacao"
  service_account = "garage-flow"
  role_arn        = aws_iam_role.homologacao_application[0].arn
  tags            = merge(local.common_tags, { env = "homologacao" })
}

data "aws_iam_policy_document" "homologacao_application_notifications" {
  count = var.enable_platform && var.enable_homologacao_workload_identity && var.enable_homologacao_notifications ? 1 : 0

  statement {
    sid       = "PublishStatusNotificationsToApprovedQueue"
    effect    = "Allow"
    actions   = ["sqs:SendMessage"]
    resources = [var.homologacao_notification_queue_arn]
  }
}

resource "aws_iam_role_policy" "homologacao_application_notifications" {
  count  = var.enable_platform && var.enable_homologacao_workload_identity && var.enable_homologacao_notifications ? 1 : 0
  name   = "garage-flow-homologacao-application-notifications"
  role   = aws_iam_role.homologacao_application[0].id
  policy = data.aws_iam_policy_document.homologacao_application_notifications[0].json
}

data "aws_iam_policy_document" "producao_application_assume" {
  count = var.enable_platform && var.enable_producao_workload_identity ? 1 : 0

  statement {
    sid     = "AllowEksPodIdentityAssume"
    effect  = "Allow"
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "producao_application" {
  count              = var.enable_platform && var.enable_producao_workload_identity ? 1 : 0
  name               = "${var.project}-producao-application"
  assume_role_policy = data.aws_iam_policy_document.producao_application_assume[0].json
  description        = "Pod Identity role for the Garage Flow producao application"
  tags               = merge(local.common_tags, { env = "producao" })
}

data "aws_iam_policy_document" "producao_application_secrets" {
  count = var.enable_platform && var.enable_producao_workload_identity ? 1 : 0

  statement {
    sid       = "ReadApprovedProducaoRuntimeSecrets"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = var.producao_application_secret_arns
  }
}

resource "aws_iam_role_policy" "producao_application_secrets" {
  count  = var.enable_platform && var.enable_producao_workload_identity ? 1 : 0
  name   = "garage-flow-producao-application-secrets"
  role   = aws_iam_role.producao_application[0].id
  policy = data.aws_iam_policy_document.producao_application_secrets[0].json
}

resource "aws_eks_pod_identity_association" "producao_application" {
  count           = var.enable_platform && var.enable_producao_workload_identity ? 1 : 0
  cluster_name    = module.eks[0].cluster_name
  namespace       = "producao"
  service_account = "garage-flow"
  role_arn        = aws_iam_role.producao_application[0].arn
  tags            = merge(local.common_tags, { env = "producao" })
}
