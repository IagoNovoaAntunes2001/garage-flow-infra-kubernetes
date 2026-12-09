variable "aws_region" {
  type    = string
  default = ""
}

variable "approved_project_account_id" {
  type    = string
  default = ""
}

variable "enable_deploy_access" {
  type    = bool
  default = false

  validation {
    condition = !var.enable_deploy_access || (
      var.aws_region != "" &&
      can(regex("^[0-9]{12}$", var.approved_project_account_id)) &&
      can(regex("^arn:aws:iam::[0-9]{12}:role/.+", var.operator_role_arn)) &&
      try(split(":", var.operator_role_arn)[4], "") == var.approved_project_account_id &&
      can(regex("^[a-z0-9][a-z0-9-]{1,56}[a-z0-9]$", var.state_bucket_name))
    )
    error_message = "Supply approved account, operator role, selected Region and state bucket before enabling deploy access."
  }
}

variable "operator_role_arn" {
  type    = string
  default = ""
}

variable "github_oidc_provider_arn" {
  description = "ARN of the GitHub OIDC provider created by bootstrap/github-oidc; empty keeps role assumption operator-only"
  type        = string
  default     = ""
}

variable "github_oidc_subjects" {
  description = "Per-deployer allowed GitHub OIDC subjects, e.g. repo:ORG/REPO:environment:homologacao"
  type        = map(list(string))
  default     = {}

  validation {
    condition     = alltrue([for subjects in values(var.github_oidc_subjects) : alltrue([for s in subjects : can(regex("^repo:[A-Za-z0-9_.-]+(@[0-9]+)?/[A-Za-z0-9_.-]+(@[0-9]+)?:(environment:[A-Za-z0-9_.-]+|ref:refs/heads/[A-Za-z0-9_./-]+)$", s))])])
    error_message = "OIDC subjects must be exact repo:OWNER/REPO:environment:NAME or repo:OWNER/REPO:ref:refs/heads/BRANCH values (no wildcards)."
  }
}

variable "state_bucket_name" {
  type    = string
  default = ""
}

variable "enable_platform_provisioning" {
  description = "Attach reviewed first-apply platform provisioning policies; service teardown/update permissions may require later reviewed additions"
  type        = bool
  default     = false
}

variable "enable_database_provisioning" {
  description = "Attach reviewed first-apply database provisioning policy; bootstrap SQL and later update/teardown permissions require separate reviewed additions"
  type        = bool
  default     = false
}

variable "enable_database_bootstrap" {
  description = "Attach temporary database bootstrap secret read/write policy; remove after the approved bootstrap checkpoint"
  type        = bool
  default     = false
}

variable "enable_auth_homologacao_provisioning" {
  description = "Attach reviewed first-apply auth homologacao provisioning policy, including scoped JWT secret bootstrap"
  type        = bool
  default     = false
}

variable "enable_platform_gateway_p1" {
  description = "Attach reviewed platform permissions to consume auth state and create Lambda invoke permissions for gateway routes"
  type        = bool
  default     = false
}

variable "enable_platform_ecr_push_w1" {
  description = "Attach reviewed temporary ECR push permissions for the approved application image checkpoint"
  type        = bool
  default     = false
}

variable "enable_platform_workload_w2" {
  description = "Attach reviewed platform permissions for the approved homologacao workload identity checkpoint"
  type        = bool
  default     = false
}

variable "enable_platform_cluster_autoscaler_w3" {
  description = "Attach reviewed platform permissions for the approved Cluster Autoscaler identity checkpoint"
  type        = bool
  default     = false
}

variable "enable_auth_production_deployer" {
  type    = bool
  default = false
}

variable "project" {
  type    = string
  default = "garage-flow"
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

variable "enable_plan_role" {
  description = "Creates a read-only role for CI terraform plan (ReadOnlyAccess plus read/lock on the three state keys)"
  type        = bool
  default     = false
}

variable "plan_oidc_subjects" {
  description = "Exact GitHub OIDC subjects allowed to assume the read-only plan role"
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for s in var.plan_oidc_subjects : can(regex("^repo:[A-Za-z0-9_.-]+(@[0-9]+)?/[A-Za-z0-9_.-]+(@[0-9]+)?:environment:[A-Za-z0-9_.-]+$", s))])
    error_message = "Plan subjects must be exact repo:OWNER/REPO:environment:NAME values (no wildcards)."
  }
}

variable "enable_auth_homologacao_notifications" {
  description = "Adds notification (SQS, DynamoDB, SES, Lambda) permissions to the auth homologacao deployer"
  type        = bool
  default     = false
}

variable "enable_platform_app_runner" {
  description = "Lets the platform deployer upload deploy bundles and start the in-VPC application deploy build"
  type        = bool
  default     = false
}
