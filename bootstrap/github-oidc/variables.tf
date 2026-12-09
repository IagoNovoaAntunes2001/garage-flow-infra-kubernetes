variable "aws_region" {
  type    = string
  default = ""
}

variable "approved_project_account_id" {
  description = "AWS account ID inside the approved Garage Flow project; used only to block the wrong project"
  type        = string
  default     = ""
}

variable "enable_github_oidc" {
  description = "Explicit opt-in; creates the account-wide GitHub OIDC identity provider"
  type        = bool
  default     = false

  validation {
    condition     = !var.enable_github_oidc || (var.aws_region != "" && can(regex("^[0-9]{12}$", var.approved_project_account_id)))
    error_message = "Supply the approved project account ID and Region before enabling the GitHub OIDC provider."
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
}

variable "owner" {
  type    = string
  default = "garage-flow-team"
}

variable "cost_center" {
  type    = string
  default = "fiap-soat"
}
