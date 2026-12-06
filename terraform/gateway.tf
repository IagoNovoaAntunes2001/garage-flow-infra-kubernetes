resource "aws_security_group" "vpc_link" {
  count       = var.enable_platform ? 1 : 0
  name        = "${var.project}-shared-api-link"
  description = "API Gateway VPC link to internal NLB"
  vpc_id      = module.vpc[0].vpc_id
}

resource "aws_security_group" "nlb" {
  count       = var.enable_platform ? 1 : 0
  name        = "${var.project}-shared-internal-nlb"
  description = "Internal NLB from API Gateway"
  vpc_id      = module.vpc[0].vpc_id
}

resource "aws_vpc_security_group_egress_rule" "link_to_nlb" {
  count                        = var.enable_platform ? 1 : 0
  security_group_id            = aws_security_group.vpc_link[0].id
  referenced_security_group_id = aws_security_group.nlb[0].id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}

resource "aws_vpc_security_group_ingress_rule" "nlb_from_link" {
  count                        = var.enable_platform ? 1 : 0
  security_group_id            = aws_security_group.nlb[0].id
  referenced_security_group_id = aws_security_group.vpc_link[0].id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}

resource "aws_vpc_security_group_egress_rule" "nlb_to_nodes" {
  count                        = var.enable_platform ? 1 : 0
  security_group_id            = aws_security_group.nlb[0].id
  referenced_security_group_id = module.eks[0].node_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 30080
  to_port                      = 30081
}

resource "aws_vpc_security_group_ingress_rule" "nodes_from_nlb" {
  count                        = var.enable_platform ? 1 : 0
  security_group_id            = module.eks[0].node_security_group_id
  referenced_security_group_id = aws_security_group.nlb[0].id
  ip_protocol                  = "tcp"
  from_port                    = 30080
  to_port                      = 30081
}

resource "aws_lb" "gateway" {
  count              = var.enable_platform ? 1 : 0
  name               = "${substr(var.project, 0, 22)}-shared-api"
  internal           = true
  load_balancer_type = "network"
  subnets            = module.vpc[0].private_subnets
  security_groups    = [aws_security_group.nlb[0].id]
}

resource "aws_lb_target_group" "application" {
  count       = var.enable_platform ? 1 : 0
  name        = "${substr(var.project, 0, 22)}-shared-api"
  port        = 30080
  protocol    = "TCP"
  target_type = "instance"
  vpc_id      = module.vpc[0].vpc_id
  health_check {
    protocol = "HTTP"
    path     = "/actuator/health/readiness"
    port     = "30081"
    matcher  = "200"
  }
}

resource "aws_autoscaling_attachment" "application" {
  count                  = var.enable_platform ? 1 : 0
  autoscaling_group_name = module.eks[0].eks_managed_node_groups["application"].node_group_autoscaling_group_names[0]
  lb_target_group_arn    = aws_lb_target_group.application[0].arn
}

resource "aws_lb_listener" "application" {
  count             = var.enable_platform ? 1 : 0
  load_balancer_arn = aws_lb.gateway[0].arn
  port              = 80
  protocol          = "TCP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.application[0].arn
  }
}

resource "aws_apigatewayv2_api" "application" {
  count         = var.enable_platform ? 1 : 0
  name          = "${var.project}-shared-api"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_vpc_link" "application" {
  count              = var.enable_platform ? 1 : 0
  name               = "${var.project}-shared-link"
  subnet_ids         = module.vpc[0].private_subnets
  security_group_ids = [aws_security_group.vpc_link[0].id]
}

resource "aws_apigatewayv2_integration" "application" {
  count                  = var.enable_platform ? 1 : 0
  api_id                 = aws_apigatewayv2_api.application[0].id
  integration_type       = "HTTP_PROXY"
  integration_method     = "ANY"
  integration_uri        = aws_lb_listener.application[0].arn
  connection_type        = "VPC_LINK"
  connection_id          = aws_apigatewayv2_vpc_link.application[0].id
  payload_format_version = "1.0"
}

# No public proxy route until the authorizer and protected routes are available.
# Tracking and approvals remain protected by opaque tokens in the application.
resource "aws_apigatewayv2_route" "public" {
  count     = var.enable_platform && var.enable_gateway_routes ? 1 : 0
  api_id    = aws_apigatewayv2_api.application[0].id
  route_key = "$default"
  target    = "integrations/${aws_apigatewayv2_integration.application[0].id}"
}

resource "aws_cloudwatch_log_group" "gateway_access" {
  count             = var.enable_platform ? 1 : 0
  name              = "/aws/apigateway/${var.project}-shared"
  retention_in_days = 14
}

resource "aws_apigatewayv2_stage" "application" {
  count       = var.enable_platform ? 1 : 0
  api_id      = aws_apigatewayv2_api.application[0].id
  name        = "$default"
  auto_deploy = true

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.gateway_access[0].arn
    format = jsonencode({
      requestId = "$context.requestId"
      routeKey  = "$context.routeKey"
      status    = "$context.status"
      latencyMs = "$context.responseLatency"
    })
  }

  dynamic "route_settings" {
    for_each = var.enable_customer_login_route ? [1] : []
    content {
      route_key              = aws_apigatewayv2_route.customer_login[0].route_key
      throttling_burst_limit = 2
      throttling_rate_limit  = 1
    }
  }
}
