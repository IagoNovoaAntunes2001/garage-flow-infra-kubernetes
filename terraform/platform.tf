data "aws_availability_zones" "available" {
  count = var.enable_platform ? 1 : 0
  state = "available"
}

module "vpc" {
  count   = var.enable_platform ? 1 : 0
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.7.3"

  name                 = "${var.project}-shared"
  cidr                 = "10.42.0.0/16"
  azs                  = slice(data.aws_availability_zones.available[0].names, 0, 2)
  private_subnets      = ["10.42.0.0/20", "10.42.16.0/20"]
  public_subnets       = ["10.42.128.0/24", "10.42.129.0/24"]
  enable_nat_gateway   = true
  single_nat_gateway   = true
  enable_dns_hostnames = true
  public_subnet_tags   = { "kubernetes.io/role/elb" = "1" }
  private_subnet_tags  = { "kubernetes.io/role/internal-elb" = "1" }
}

module "eks" {
  count   = var.enable_platform ? 1 : 0
  source  = "terraform-aws-modules/eks/aws"
  version = "21.25.0"

  name                                     = "${var.project}-shared"
  kubernetes_version                       = var.kubernetes_version
  vpc_id                                   = module.vpc[0].vpc_id
  subnet_ids                               = module.vpc[0].private_subnets
  endpoint_public_access                   = true
  endpoint_private_access                  = true
  endpoint_public_access_cidrs             = var.eks_public_access_cidrs
  enable_cluster_creator_admin_permissions = false
  kms_key_administrators                   = [var.cluster_admin_role_arn]
  enable_irsa                              = false
  access_entries = {
    cluster_admin = {
      principal_arn = var.cluster_admin_role_arn
      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }
  addons = merge(
    {
      coredns    = {}
      kube-proxy = {}
      vpc-cni = merge(
        { before_compute = true },
        var.enable_homologacao_workload_identity ? {
          configuration_values = jsonencode({
            enableNetworkPolicy = "true"
          })
        } : {},
      )
      metrics-server         = {}
      eks-pod-identity-agent = {}
    },
    var.enable_homologacao_workload_identity ? {
      aws-secrets-store-csi-driver-provider = {
        configuration_values = jsonencode({
          awsRegion = var.aws_region
          "secrets-store-csi-driver" = {
            tokenRequests = [
              { audience = "sts.amazonaws.com" },
              { audience = "pods.eks.amazonaws.com" }
            ]
          }
        })
      }
    } : {},
  )
  eks_managed_node_groups = {
    application = {
      instance_types = [var.node_instance_type]
      min_size       = 2
      max_size       = 3
      desired_size   = 2
    }
  }
}

resource "aws_ecr_repository" "application" {
  count                = var.enable_platform ? 1 : 0
  name                 = "${var.project}-shared"
  image_tag_mutability = "IMMUTABLE"
  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_security_group" "secrets_endpoint" {
  count       = var.enable_platform ? 1 : 0
  name        = "${var.project}-shared-secrets-endpoint"
  description = "Private Secrets Manager interface endpoint"
  vpc_id      = module.vpc[0].vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "secrets_from_nodes" {
  count                        = var.enable_platform ? 1 : 0
  security_group_id            = aws_security_group.secrets_endpoint[0].id
  referenced_security_group_id = module.eks[0].node_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

# Lambda-to-endpoint ingress is owned by the Lambda state after bootstrap.
resource "aws_vpc_endpoint" "secretsmanager" {
  count               = var.enable_platform ? 1 : 0
  vpc_id              = module.vpc[0].vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = module.vpc[0].private_subnets
  security_group_ids  = [aws_security_group.secrets_endpoint[0].id]
}

locals {
  enable_sqs_endpoint = var.enable_platform && var.enable_homologacao_notifications
}

resource "aws_security_group" "sqs_endpoint" {
  count       = local.enable_sqs_endpoint ? 1 : 0
  name        = "${var.project}-shared-sqs-endpoint"
  description = "Private SQS interface endpoint for homologacao notifications"
  vpc_id      = module.vpc[0].vpc_id
  tags        = merge(local.common_tags, { env = "homologacao" })
}

resource "aws_vpc_security_group_ingress_rule" "sqs_from_nodes" {
  count                        = local.enable_sqs_endpoint ? 1 : 0
  security_group_id            = aws_security_group.sqs_endpoint[0].id
  referenced_security_group_id = module.eks[0].node_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
}

data "aws_iam_policy_document" "sqs_endpoint" {
  count = local.enable_sqs_endpoint ? 1 : 0

  statement {
    sid     = "AllowApprovedNotificationQueuePublishOnly"
    effect  = "Allow"
    actions = ["sqs:SendMessage"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${var.approved_project_account_id}:role/garage-flow-homologacao-application"]
    }

    resources = [var.homologacao_notification_queue_arn]
  }
}

resource "aws_vpc_endpoint" "sqs" {
  count               = local.enable_sqs_endpoint ? 1 : 0
  vpc_id              = module.vpc[0].vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.sqs"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = module.vpc[0].private_subnets
  security_group_ids  = [aws_security_group.sqs_endpoint[0].id]
  policy              = data.aws_iam_policy_document.sqs_endpoint[0].json
  tags                = merge(local.common_tags, { env = "homologacao" })
}
