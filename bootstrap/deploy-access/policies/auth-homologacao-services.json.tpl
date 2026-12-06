{
  "Version": "2012-10-17",
  "Id": "IamPolicyAutopilotReviewed",
  "Statement": [
    {
      "Sid": "ManageAuthLogGroups",
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogGroup",
        "logs:ListTagsForResource",
        "logs:PutRetentionPolicy",
        "logs:TagResource"
      ],
      "Resource": [
        "arn:aws:logs:${aws_region}:${project_account_id}:log-group:/aws/lambda/garage-flow-homologacao-customer-auth*",
        "arn:aws:logs:${aws_region}:${project_account_id}:log-group:/aws/lambda/garage-flow-homologacao-jwt-authorizer*"
      ]
    },
    {
      "Sid": "ListAuthLogGroupsForTerraformRefresh",
      "Effect": "Allow",
      "Action": [
        "logs:DescribeLogGroups"
      ],
      "Resource": "*"
    },
    {
      "Sid": "ManageAuthExecutionRoles",
      "Effect": "Allow",
      "Action": [
        "iam:AttachRolePolicy",
        "iam:CreateRole",
        "iam:GetRole",
        "iam:GetRolePolicy",
        "iam:ListAttachedRolePolicies",
        "iam:ListRolePolicies",
        "iam:ListRoleTags",
        "iam:PutRolePolicy",
        "iam:TagRole"
      ],
      "Resource": [
        "arn:aws:iam::${project_account_id}:role/garage-flow-homologacao-customer-auth-execution",
        "arn:aws:iam::${project_account_id}:role/garage-flow-homologacao-jwt-authorizer"
      ]
    },
    {
      "Sid": "PassAuthExecutionRolesToLambda",
      "Effect": "Allow",
      "Action": [
        "iam:PassRole"
      ],
      "Resource": [
        "arn:aws:iam::${project_account_id}:role/garage-flow-homologacao-customer-auth-execution",
        "arn:aws:iam::${project_account_id}:role/garage-flow-homologacao-jwt-authorizer"
      ],
      "Condition": {
        "StringEquals": {
          "iam:PassedToService": "lambda.amazonaws.com"
        }
      }
    },
    {
      "Sid": "ManageAuthNetworkResources",
      "Effect": "Allow",
      "Action": [
        "ec2:AuthorizeSecurityGroupEgress",
        "ec2:AuthorizeSecurityGroupIngress",
        "ec2:CreateSecurityGroup",
        "ec2:CreateTags",
        "ec2:RevokeSecurityGroupEgress"
      ],
      "Resource": [
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group-rule/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:vpc/*"
      ]
    },
    {
      "Sid": "ReadAuthNetworkConfiguration",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeNetworkInterfaces",
        "ec2:DescribeSecurityGroupRules",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeSubnets",
        "ec2:DescribeTags",
        "ec2:DescribeVpcs"
      ],
      "Resource": "*"
    },
    {
      "Sid": "ManageAuthFunctions",
      "Effect": "Allow",
      "Action": [
        "lambda:CreateFunction",
        "lambda:GetFunction",
        "lambda:GetFunctionCodeSigningConfig",
        "lambda:GetFunctionConcurrency",
        "lambda:GetFunctionConfiguration",
        "lambda:GetFunctionRecursionConfig",
        "lambda:GetRuntimeManagementConfig",
        "lambda:ListTags",
        "lambda:ListVersionsByFunction",
        "lambda:PutFunctionConcurrency",
        "lambda:TagResource"
      ],
      "Resource": [
        "arn:aws:lambda:${aws_region}:${project_account_id}:function:garage-flow-homologacao-customer-auth",
        "arn:aws:lambda:${aws_region}:${project_account_id}:function:garage-flow-homologacao-jwt-authorizer"
      ]
    },
    {
      "Sid": "BootstrapHomologacaoJwtSecrets",
      "Effect": "Allow",
      "Action": [
        "secretsmanager:CreateSecret",
        "secretsmanager:DescribeSecret",
        "secretsmanager:GetSecretValue",
        "secretsmanager:PutSecretValue",
        "secretsmanager:TagResource"
      ],
      "Resource": [
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/homologacao/jwt-*"
      ]
    }
  ]
}
