locals {
  enable_cluster_autoscaler = var.enable_platform && var.enable_cluster_autoscaler
}

data "aws_iam_policy_document" "cluster_autoscaler_assume" {
  count = local.enable_cluster_autoscaler ? 1 : 0

  statement {
    sid     = "AllowEksPodIdentityAssume"
    effect  = "Allow"
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/eks-cluster-arn"
      values   = [module.eks[0].cluster_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/kubernetes-namespace"
      values   = ["kube-system"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/kubernetes-service-account"
      values   = ["cluster-autoscaler"]
    }
  }
}

resource "aws_iam_role" "cluster_autoscaler" {
  count              = local.enable_cluster_autoscaler ? 1 : 0
  name               = "${var.project}-shared-cluster-autoscaler"
  assume_role_policy = data.aws_iam_policy_document.cluster_autoscaler_assume[0].json
  description        = "Pod Identity role for the Kubernetes Cluster Autoscaler"
  tags               = local.common_tags
}

data "aws_iam_policy_document" "cluster_autoscaler" {
  count = local.enable_cluster_autoscaler ? 1 : 0

  statement {
    sid    = "ScaleApprovedClusterAutoScalingGroups"
    effect = "Allow"
    actions = [
      "autoscaling:SetDesiredCapacity",
      "autoscaling:TerminateInstanceInAutoScalingGroup",
    ]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/k8s.io/cluster-autoscaler/enabled"
      values   = ["true"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/k8s.io/cluster-autoscaler/${var.project}-shared"
      values   = ["owned"]
    }
  }

  statement {
    sid    = "ReadClusterCapacityMetadata"
    effect = "Allow"
    actions = [
      "autoscaling:DescribeAutoScalingGroups",
      "autoscaling:DescribeAutoScalingInstances",
      "autoscaling:DescribeLaunchConfigurations",
      "autoscaling:DescribeScalingActivities",
      "autoscaling:DescribeTags",
      "ec2:DescribeImages",
      "ec2:DescribeInstanceTypes",
      "ec2:DescribeLaunchTemplateVersions",
      "ec2:GetInstanceTypesFromInstanceRequirements",
      "eks:DescribeNodegroup",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "cluster_autoscaler" {
  count  = local.enable_cluster_autoscaler ? 1 : 0
  name   = "${var.project}-shared-cluster-autoscaler"
  role   = aws_iam_role.cluster_autoscaler[0].id
  policy = data.aws_iam_policy_document.cluster_autoscaler[0].json
}

resource "aws_eks_pod_identity_association" "cluster_autoscaler" {
  count           = local.enable_cluster_autoscaler ? 1 : 0
  cluster_name    = module.eks[0].cluster_name
  namespace       = "kube-system"
  service_account = "cluster-autoscaler"
  role_arn        = aws_iam_role.cluster_autoscaler[0].arn
  tags            = local.common_tags

  depends_on = [aws_iam_role_policy.cluster_autoscaler]
}
