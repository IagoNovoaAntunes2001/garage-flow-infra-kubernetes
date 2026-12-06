locals {
  common_tags = merge(
    {
      project = var.project
      env     = var.environment
      service = var.service
    },
    var.owner != "" ? { owner = var.owner } : {},
    var.cost_center != "" ? { "cost-center" = var.cost_center } : {},
  )
}

# The login route is a second pass over this state, after the function exists.
data "terraform_remote_state" "auth" {
  count   = var.enable_platform && var.enable_gateway_routes ? 1 : 0
  backend = "s3"
  config = {
    bucket       = var.auth_state_bucket
    key          = var.auth_state_key
    region       = var.aws_region
    use_lockfile = true
  }
}

resource "aws_apigatewayv2_integration" "customer_login" {
  count                  = var.enable_platform && var.enable_customer_login_route ? 1 : 0
  api_id                 = aws_apigatewayv2_api.application[0].id
  integration_type       = "AWS_PROXY"
  integration_method     = "POST"
  integration_uri        = data.terraform_remote_state.auth[0].outputs.auth_lambda_invoke_arn
  payload_format_version = "2.0"
  timeout_milliseconds   = 10000

  lifecycle {
    precondition {
      condition = (
        var.aws_region != "" && var.auth_state_bucket != "" && var.auth_state_key != "" &&
        data.terraform_remote_state.auth[0].outputs.auth_lambda_invoke_arn != null
      )
      error_message = "Resolve the approved backend/state and platform API outputs before enabling the login route."
    }
  }
}

resource "aws_apigatewayv2_route" "customer_login" {
  count              = var.enable_platform && var.enable_customer_login_route ? 1 : 0
  api_id             = aws_apigatewayv2_api.application[0].id
  route_key          = "POST /api/v1/auth/customer/token"
  target             = "integrations/${aws_apigatewayv2_integration.customer_login[0].id}"
  authorization_type = "NONE"
}

resource "aws_lambda_permission" "customer_login" {
  count         = var.enable_platform && var.enable_customer_login_route ? 1 : 0
  statement_id  = "AllowCustomerLoginFromApiGateway"
  action        = "lambda:InvokeFunction"
  function_name = data.terraform_remote_state.auth[0].outputs.auth_lambda_arn
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.application[0].execution_arn}/*/POST/api/v1/auth/customer/token"
}

resource "aws_apigatewayv2_authorizer" "application" {
  count                             = var.enable_platform && var.enable_gateway_routes ? 1 : 0
  api_id                            = aws_apigatewayv2_api.application[0].id
  authorizer_type                   = "REQUEST"
  name                              = "route-scoped-jwt"
  authorizer_uri                    = data.terraform_remote_state.auth[0].outputs.authorizer_lambda_invoke_arn
  authorizer_payload_format_version = "2.0"
  enable_simple_responses           = true
  authorizer_result_ttl_in_seconds  = 0
  identity_sources                  = ["$request.header.Authorization"]
}

resource "aws_lambda_permission" "authorizer" {
  count         = var.enable_platform && var.enable_gateway_routes ? 1 : 0
  statement_id  = "AllowApiGatewayAuthorizer"
  action        = "lambda:InvokeFunction"
  function_name = data.terraform_remote_state.auth[0].outputs.authorizer_lambda_arn
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.application[0].execution_arn}/authorizers/${aws_apigatewayv2_authorizer.application[0].id}"
}

resource "aws_apigatewayv2_route" "admin" {
  for_each           = var.enable_platform && var.enable_gateway_routes ? toset(["ANY /api/v1/admin", "ANY /api/v1/admin/{proxy+}"]) : toset([])
  api_id             = aws_apigatewayv2_api.application[0].id
  route_key          = each.value
  target             = "integrations/${aws_apigatewayv2_integration.application[0].id}"
  authorization_type = "CUSTOM"
  authorizer_id      = aws_apigatewayv2_authorizer.application[0].id
}

resource "aws_apigatewayv2_route" "customer_orders" {
  for_each           = var.enable_platform && var.enable_gateway_routes ? toset(["GET /api/v1/customer/service-orders", "GET /api/v1/customer/service-orders/{serviceOrderId}"]) : toset([])
  api_id             = aws_apigatewayv2_api.application[0].id
  route_key          = each.value
  target             = "integrations/${aws_apigatewayv2_integration.application[0].id}"
  authorization_type = "CUSTOM"
  authorizer_id      = aws_apigatewayv2_authorizer.application[0].id
}
