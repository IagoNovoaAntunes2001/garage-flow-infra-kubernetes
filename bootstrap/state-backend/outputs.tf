output "state_bucket_name" {
  value = try(aws_s3_bucket.state[0].bucket, null)
}

output "state_bucket_arn" {
  value = try(aws_s3_bucket.state[0].arn, null)
}

output "state_access_log_bucket_name" {
  value = try(aws_s3_bucket.state_access_logs[0].bucket, null)
}

output "bootstrap_state_key" {
  description = "Remote key for this bootstrap state after migration"
  value       = "garage-flow-infra-kubernetes/bootstrap-state-backend/terraform.tfstate"
}

output "managed_state_keys" {
  description = "Approved key topology; outputs are metadata, not state contents"
  value = {
    platform         = "garage-flow-infra-kubernetes/shared/terraform.tfstate"
    database         = "garage-flow-infra-database/shared/terraform.tfstate"
    auth_homologacao = "garage-flow-auth-lambda/homologacao/terraform.tfstate"
    auth_producao    = "garage-flow-auth-lambda/producao/terraform.tfstate"
  }
}
