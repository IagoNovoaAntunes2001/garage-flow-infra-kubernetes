{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ManageNotificationQueues",
      "Effect": "Allow",
      "Action": [
        "sqs:CreateQueue",
        "sqs:GetQueueAttributes",
        "sqs:GetQueueUrl",
        "sqs:ListQueueTags",
        "sqs:SetQueueAttributes",
        "sqs:TagQueue"
      ],
      "Resource": [
        "arn:aws:sqs:${aws_region}:${project_account_id}:garage-flow-homologacao-status-notifications.fifo",
        "arn:aws:sqs:${aws_region}:${project_account_id}:garage-flow-homologacao-status-notifications-dlq.fifo"
      ]
    },
    {
      "Sid": "ManageNotificationIdempotencyTable",
      "Effect": "Allow",
      "Action": [
        "dynamodb:CreateTable",
        "dynamodb:DescribeContinuousBackups",
        "dynamodb:DescribeTable",
        "dynamodb:DescribeTimeToLive",
        "dynamodb:ListTagsOfResource",
        "dynamodb:TagResource",
        "dynamodb:UpdateTable",
        "dynamodb:UpdateTimeToLive"
      ],
      "Resource": "arn:aws:dynamodb:${aws_region}:${project_account_id}:table/garage-flow-homologacao-notification-idempotency"
    },
    {
      "Sid": "ManageNotificationSenderIdentity",
      "Effect": "Allow",
      "Action": [
        "ses:CreateEmailIdentity",
        "ses:GetEmailIdentity",
        "ses:ListTagsForResource",
        "ses:TagResource"
      ],
      "Resource": "arn:aws:ses:${aws_region}:${project_account_id}:identity/*"
    },
    {
      "Sid": "ManageNotificationExecutionRole",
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
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-homologacao-status-notifications-execution"
    },
    {
      "Sid": "PassNotificationExecutionRoleToLambda",
      "Effect": "Allow",
      "Action": "iam:PassRole",
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-homologacao-status-notifications-execution",
      "Condition": {
        "StringEquals": {
          "iam:PassedToService": "lambda.amazonaws.com"
        }
      }
    },
    {
      "Sid": "ManageNotificationLogGroup",
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogGroup",
        "logs:ListTagsForResource",
        "logs:PutRetentionPolicy",
        "logs:TagResource"
      ],
      "Resource": "arn:aws:logs:${aws_region}:${project_account_id}:log-group:/aws/lambda/garage-flow-homologacao-status-notifications*"
    },
    {
      "Sid": "ManageNotificationFunctionAndUpdateAuthFunctions",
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
        "lambda:TagResource",
        "lambda:UpdateFunctionCode",
        "lambda:UpdateFunctionConfiguration"
      ],
      "Resource": [
        "arn:aws:lambda:${aws_region}:${project_account_id}:function:garage-flow-homologacao-status-notifications",
        "arn:aws:lambda:${aws_region}:${project_account_id}:function:garage-flow-homologacao-customer-auth",
        "arn:aws:lambda:${aws_region}:${project_account_id}:function:garage-flow-homologacao-jwt-authorizer"
      ]
    },
    {
      "Sid": "ManageNotificationEventSourceMapping",
      "Effect": "Allow",
      "Action": [
        "lambda:CreateEventSourceMapping",
        "lambda:GetEventSourceMapping",
        "lambda:ListEventSourceMappings",
        "lambda:ListTags",
        "lambda:TagResource",
        "lambda:UpdateEventSourceMapping"
      ],
      "Resource": "*"
    }
  ]
}
