resource "aws_vpc_security_group_ingress_rule" "nodes_from_cluster_datadog_admission" {
  count                        = var.enable_platform && var.enable_datadog_admission_networking ? 1 : 0
  security_group_id            = module.eks[0].node_security_group_id
  referenced_security_group_id = module.eks[0].cluster_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 8000
  to_port                      = 8000
  description                  = "EKS control plane to Datadog Admission Controller"
}
