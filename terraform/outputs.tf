output "common_tags" {
  description = "Base tags that will be applied by this repository"
  value       = local.common_tags
}

output "vpc_id" {
  value = try(module.vpc[0].vpc_id, null)
}

output "private_subnet_ids" {
  value = try(module.vpc[0].private_subnets, [])
}

output "cluster_name" {
  value = try(module.eks[0].cluster_name, null)
}

output "node_security_group_id" {
  value = try(module.eks[0].node_security_group_id, null)
}

output "secrets_manager_endpoint_security_group_id" {
  value = try(aws_security_group.secrets_endpoint[0].id, null)
}

output "secrets_manager_endpoint_id" {
  value = try(aws_vpc_endpoint.secretsmanager[0].id, null)
}

output "sqs_endpoint_id" {
  value = try(aws_vpc_endpoint.sqs[0].id, null)
}

output "ecr_repository_url" {
  value = try(aws_ecr_repository.application[0].repository_url, null)
}

output "api_gateway_id" {
  value = try(aws_apigatewayv2_api.application[0].id, null)
}

output "api_gateway_execution_arn" {
  value = try(aws_apigatewayv2_api.application[0].execution_arn, null)
}

output "api_gateway_url" {
  value = try(aws_apigatewayv2_stage.application[0].invoke_url, null)
}

output "homologacao_application_role_arn" {
  value = try(aws_iam_role.homologacao_application[0].arn, null)
}

output "homologacao_pod_identity_association_id" {
  value = try(aws_eks_pod_identity_association.homologacao_application[0].association_id, null)
}

output "cluster_autoscaler_role_arn" {
  value = try(aws_iam_role.cluster_autoscaler[0].arn, null)
}

output "cluster_autoscaler_pod_identity_association_id" {
  value = try(aws_eks_pod_identity_association.cluster_autoscaler[0].association_id, null)
}

output "app_deploy_project_name" {
  value = try(aws_codebuild_project.deploy_runner[0].name, null)
}

output "app_deploy_artifact_bucket" {
  value = try(aws_s3_bucket.deploy_artifacts[0].bucket, null)
}
