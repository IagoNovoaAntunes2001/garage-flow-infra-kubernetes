{
  "Version": "2012-10-17",
  "Id": "IamPolicyAutopilotReviewed",
  "Statement": [
    {
      "Sid": "ReadEcrAuthorizationToken",
      "Effect": "Allow",
      "Action": [
        "ecr:GetAuthorizationToken"
      ],
      "Resource": "*"
    },
    {
      "Sid": "PushGarageFlowSharedImage",
      "Effect": "Allow",
      "Action": [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:CompleteLayerUpload",
        "ecr:DescribeImages",
        "ecr:InitiateLayerUpload",
        "ecr:PutImage",
        "ecr:UploadLayerPart"
      ],
      "Resource": [
        "arn:aws:ecr:${aws_region}:${project_account_id}:repository/garage-flow-shared"
      ]
    }
  ]
}
