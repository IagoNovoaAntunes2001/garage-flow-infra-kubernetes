variable "aws_region" {
  description = "Selected Region confirmed in AWS Settings; required when enabling the deploy role"
  type        = string
  default     = ""
}

variable "approved_project_account_id" {
  description = "AWS account ID inside the approved Garage Flow project; used only to block the wrong project"
  type        = string
  default     = ""
}

variable "enable_deploy_role" {
  description = "Explicit opt-in only for the approved IAM bootstrap checkpoint"
  type        = bool
  default     = false

  validation {
    condition = !var.enable_deploy_role || (
      var.aws_region != "" &&
      can(regex("^[0-9]{12}$", var.approved_project_account_id)) &&
      can(regex("^arn:aws:iam::[0-9]{12}:role/.+", var.operator_role_arn)) &&
      try(split(":", var.operator_role_arn)[4], "") == var.approved_project_account_id &&
      can(regex("^[a-z0-9][a-z0-9-]{1,56}[a-z0-9]$", var.state_bucket_name)) &&
      length(var.state_bucket_name) <= 58
    )
    error_message = "Supply the approved project account ID, operator role ARN, selected Region and bucket name before enabling the deploy role."
  }
}

variable "operator_role_arn" {
  description = "Existing approved operator role allowed to assume the bootstrap deployer; never an IAM user or wildcard"
  type        = string
  default     = ""
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket approved for Terraform states; access log bucket derives a -logs suffix"
  type        = string
  default     = ""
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
