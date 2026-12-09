variable "aws_region" {
  description = "Selected Region confirmed in AWS Settings; required when enabling resources"
  type        = string
  default     = ""
}

variable "approved_project_account_id" {
  description = "AWS account ID inside the approved Garage Flow project; used only to block the wrong project"
  type        = string
  default     = ""
}

variable "enable_platform" {
  description = "Explicit opt-in after Region, project, billing, state and plan approval"
  type        = bool
  default     = false

  validation {
    condition = !var.enable_platform || (
      var.aws_region != "" &&
      can(regex("^[0-9]{12}$", var.approved_project_account_id)) &&
      can(regex("^arn:[^:]+:iam::[0-9]{12}:role/.+", var.cluster_admin_role_arn)) &&
      try(split(":", var.cluster_admin_role_arn)[4], "") == var.approved_project_account_id &&
      var.kubernetes_version != "" &&
      length(var.eks_public_access_cidrs) > 0 &&
      alltrue([for cidr in var.eks_public_access_cidrs : cidr != "0.0.0.0/0" && can(cidrhost(cidr, 0))])
    )
    error_message = "Confirm the project account ID, selected Region, administrator role, EKS version and restricted API CIDRs first."
  }
}

variable "enable_customer_login_route" {
  description = "Disabled until gateway foundation, auth Lambda, throttling and checkpoints are complete"
  type        = bool
  default     = false

  validation {
    condition     = !var.enable_customer_login_route || (var.enable_platform && var.enable_gateway_routes)
    error_message = "The login route requires the platform and route-scoped authorizer."
  }
}

variable "enable_gateway_routes" {
  description = "Second-pass opt-in after the auth functions, secrets and explicit protected routes exist"
  type        = bool
  default     = false
}

variable "enable_homologacao_workload_identity" {
  description = "Create the homologacao application Pod Identity role/association and secrets-store CSI addon"
  type        = bool
  default     = false

  validation {
    condition = !var.enable_homologacao_workload_identity || (
      var.enable_platform &&
      length(var.homologacao_application_secret_arns) == 4 &&
      alltrue([for arn in var.homologacao_application_secret_arns : can(regex("^arn:aws:secretsmanager:${var.aws_region}:${var.approved_project_account_id}:secret:garage-flow/homologacao/(database-app|jwt|jwt-customer|integration)-.+$", arn))])
    )
    error_message = "Homologacao workload identity requires the platform and exactly four approved homologacao runtime secret ARNs."
  }
}

variable "homologacao_application_secret_arns" {
  description = "Exact homologacao runtime secret ARNs readable by the application Pod Identity role; never secret values"
  type        = list(string)
  default     = []
}

variable "enable_homologacao_notifications" {
  description = "Allow the homologacao application Pod Identity to publish only to the approved notification FIFO queue"
  type        = bool
  default     = false

  validation {
    condition = !var.enable_homologacao_notifications || (
      var.enable_platform &&
      var.enable_homologacao_workload_identity &&
      can(regex("^arn:aws:sqs:${var.aws_region}:${var.approved_project_account_id}:garage-flow-homologacao-status-notifications\\.fifo$", var.homologacao_notification_queue_arn))
    )
    error_message = "Notification publishing requires platform/workload identity and the exact approved homologacao FIFO queue ARN."
  }
}

variable "homologacao_notification_queue_arn" {
  description = "Exact function-owned notification FIFO queue ARN; metadata only, not a secret"
  type        = string
  default     = ""
}

variable "cluster_admin_role_arn" {
  description = "Stable, approved EKS administrator role ARN"
  type        = string
  default     = ""
}

variable "eks_public_access_cidrs" {
  description = "Trusted EKS API CIDRs; never the entire internet"
  type        = list(string)
  default     = []
}

variable "kubernetes_version" {
  description = "Supported EKS version verified in the selected Region"
  type        = string
  default     = ""
}

variable "node_instance_type" {
  type    = string
  default = "t3.small"
}

variable "enable_cluster_autoscaler" {
  description = "Create the Cluster Autoscaler Pod Identity role/association; Helm installation still requires a separate approved checkpoint"
  type        = bool
  default     = false

  validation {
    condition     = !var.enable_cluster_autoscaler || var.enable_platform
    error_message = "Cluster Autoscaler identity requires the platform to be enabled."
  }
}

variable "enable_datadog_admission_networking" {
  description = "Allow the EKS control plane to reach the Datadog Admission Controller on node TCP 8000"
  type        = bool
  default     = false

  validation {
    condition     = !var.enable_datadog_admission_networking || var.enable_platform
    error_message = "Datadog admission networking requires the platform to be enabled."
  }
}

variable "auth_state_bucket" {
  description = "Read-only backend bucket for the function-owned state; no secret values"
  type        = string
  default     = ""
}

variable "auth_state_key" {
  description = "Approved auth Lambda state key for this environment"
  type        = string
  default     = ""
}

variable "project" {
  description = "Project tag applied to all resources"
  type        = string
  default     = "garage-flow"
}

variable "service" {
  description = "Service/repository tag applied to resources owned here"
  type        = string
  default     = "garage-flow-infra-kubernetes"
}

variable "environment" {
  description = "Logical environment or shared partition represented by this configuration"
  type        = string
  default     = "shared"

  validation {
    condition     = contains(["homologacao", "producao", "shared"], var.environment)
    error_message = "Environment must be homologacao, producao or shared."
  }
}

variable "owner" {
  description = "Owner tag approved for all Garage Flow resources"
  type        = string
  default     = "garage-flow-team"
}

variable "cost_center" {
  description = "Cost-center tag approved for all Garage Flow resources"
  type        = string
  default     = "fiap-soat"
}

variable "enable_app_deploy_runner" {
  description = "Creates the in-VPC CodeBuild runner and artifact bucket used by the application deploy pipeline"
  type        = bool
  default     = false
}

variable "app_deploy_namespaces" {
  description = "Kubernetes namespaces the runner may edit"
  type        = list(string)
  default     = ["homologacao", "producao"]
}

variable "enable_producao_workload_identity" {
  description = "Creates the Pod Identity role for the Garage Flow producao application (shared cluster, namespace producao)"
  type        = bool
  default     = false

  validation {
    condition = !var.enable_producao_workload_identity || (
      var.enable_platform &&
      length(var.producao_application_secret_arns) == 4 &&
      alltrue([for arn in var.producao_application_secret_arns : can(regex("^arn:aws:secretsmanager:${var.aws_region}:${var.approved_project_account_id}:secret:garage-flow/producao/(database-app|jwt|jwt-customer|integration)-.+$", arn))])
    )
    error_message = "Producao workload identity requires the platform and exactly four approved producao runtime secret ARNs."
  }
}

variable "producao_application_secret_arns" {
  description = "Exact producao runtime secret ARNs readable by the application Pod Identity role; never secret values"
  type        = list(string)
  default     = []
}
