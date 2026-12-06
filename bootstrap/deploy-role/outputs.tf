output "state_backend_deployer_role_arn" {
  description = "Use only in the approved local backend bootstrap execution context"
  value       = try(aws_iam_role.state_backend_deployer[0].arn, null)
}

output "bootstrap_state_key" {
  value = "garage-flow-infra-kubernetes/bootstrap-deploy-role/terraform.tfstate"
}
