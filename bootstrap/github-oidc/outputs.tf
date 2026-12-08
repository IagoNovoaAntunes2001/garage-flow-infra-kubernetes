output "github_oidc_provider_arn" {
  description = "Pass to bootstrap/deploy-access as github_oidc_provider_arn"
  value       = try(aws_iam_openid_connect_provider.github[0].arn, "")
}
