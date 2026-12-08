locals {
  common_tags = {
    project       = var.project
    env           = var.environment
    service       = var.service
    owner         = var.owner
    "cost-center" = var.cost_center
  }
}

resource "aws_iam_openid_connect_provider" "github" {
  count          = var.enable_github_oidc ? 1 : 0
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
  tags           = local.common_tags
}
