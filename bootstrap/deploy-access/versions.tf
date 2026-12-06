terraform {
  required_version = ">= 1.11.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.71.0"
    }
  }
}

provider "aws" {
  region = var.aws_region != "" ? var.aws_region : "us-east-2"

  allowed_account_ids = var.enable_deploy_access ? [var.approved_project_account_id] : []
}
