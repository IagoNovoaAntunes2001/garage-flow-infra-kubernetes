{
  "Version": "2012-10-17",
  "Id": "IamPolicyAutopilotReviewed",
  "Statement": [
    {
      "Sid": "ReadAuthHomologacaoRemoteState",
      "Effect": "Allow",
      "Action": [
        "s3:GetObject"
      ],
      "Resource": [
        "arn:aws:s3:::garage-flow-tfstate-65bffaaaac8a-us-east-2/garage-flow-auth-lambda/homologacao/terraform.tfstate"
      ]
    },
    {
      "Sid": "AllowApiGatewayInvokePermissions",
      "Effect": "Allow",
      "Action": [
        "lambda:AddPermission",
        "lambda:GetPolicy"
      ],
      "Resource": [
        "arn:aws:lambda:${aws_region}:${project_account_id}:function:garage-flow-homologacao-customer-auth",
        "arn:aws:lambda:${aws_region}:${project_account_id}:function:garage-flow-homologacao-jwt-authorizer"
      ]
    }
  ]
}
