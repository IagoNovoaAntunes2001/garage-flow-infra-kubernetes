{
  "Version": "2012-10-17",
  "Id": "IamPolicyAutopilotReviewed",
  "Statement": [
    {
      "Sid": "CreateRdsServiceLinkedRoleWhenAbsent",
      "Effect": "Allow",
      "Action": [
        "iam:CreateServiceLinkedRole"
      ],
      "Resource": [
        "arn:aws:iam::${project_account_id}:role/aws-service-role/rds.amazonaws.com/AWSServiceRoleForRDS"
      ],
      "Condition": {
        "StringEquals": {
          "iam:AWSServiceName": "rds.amazonaws.com"
        }
      }
    }
  ]
}
