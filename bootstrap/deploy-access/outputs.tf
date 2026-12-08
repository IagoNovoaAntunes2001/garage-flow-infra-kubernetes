output "deployer_role_names" {
  value = { for key, role in aws_iam_role.deployer : key => role.name }
}

output "state_keys" {
  value = { for key, deployer in local.deployers : key => deployer.state_key }
}

output "plan_role_arn" {
  value = length(aws_iam_role.plan) > 0 ? aws_iam_role.plan[0].arn : ""
}
