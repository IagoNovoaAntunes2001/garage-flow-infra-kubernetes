variable "aws_region" {
  description = "Selected Region confirmed in AWS Settings; required when enabling the backend"
  type        = string
  default     = ""
}

variable "approved_project_account_id" {
  description = "AWS account ID inside the approved Garage Flow project; used only to block the wrong project"
  type        = string
  default     = ""
}

variable "enable_state_backend" {
  description = "Explicit opt-in only for the approved backend bootstrap checkpoint"
  type        = bool
  default     = false

  validation {
    condition = !var.enable_state_backend || (
      var.aws_region != "" &&
      can(regex("^[0-9]{12}$", var.approved_project_account_id)) &&
      can(regex("^arn:aws:iam::[0-9]{12}:role/garage-flow-state-backend-deployer$", var.state_backend_deploy_role_arn)) &&
      try(split(":", var.state_backend_deploy_role_arn)[4], "") == var.approved_project_account_id &&
      can(regex("^[a-z0-9][a-z0-9-]{1,56}[a-z0-9]$", var.state_bucket_name)) &&
      length(var.state_bucket_name) <= 58
    )
    error_message = "Supply the approved project account ID, deployer role ARN, selected Region and a valid hyphenated state bucket name before enabling the backend."
  }
}

variable "state_backend_deploy_role_arn" {
  description = "Bootstrap deployer role ARN recorded for runbook/backend validation; temporary credentials must be injected outside Terraform"
  type        = string
  default     = ""
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket approved for Terraform states; access log bucket derives a -logs suffix"
  type        = string
  default     = ""
}

variable "state_kms_key_arn" {
  description = "Optional approved CMK ARN for state encryption; SSE-S3 is used when empty"
  type        = string
  default     = ""

  validation {
    condition = (
      var.state_kms_key_arn == "" ||
      can(regex("^arn:aws:kms:[a-z0-9-]+:[0-9]{12}:key/[0-9a-f-]{36}$", var.state_kms_key_arn))
    )
    error_message = "State KMS key must be empty or a valid KMS key ARN."
  }
}

variable "enable_state_access_logs" {
  description = "Create a separate encrypted access-log bucket and enable S3 access logging for the state bucket"
  type        = bool
  default     = true
}

variable "access_log_retention_days" {
  description = "Expiration for state access logs; keep enough evidence for the temporary demonstration"
  type        = number
  default     = 30

  validation {
    condition     = var.access_log_retention_days >= 7 && var.access_log_retention_days <= 365
    error_message = "Access log retention must be between 7 and 365 days."
  }
}

variable "project" {
  type    = string
  default = "garage-flow"
}

variable "service" {
  type    = string
  default = "garage-flow-infra-kubernetes"
}

variable "environment" {
  type    = string
  default = "shared"

  validation {
    condition     = contains(["homologacao", "producao", "shared"], var.environment)
    error_message = "Environment must be homologacao, producao or shared."
  }
}

variable "owner" {
  type    = string
  default = "garage-flow-team"
}

variable "cost_center" {
  type    = string
  default = "fiap-soat"
}
