{
  "Version": "2012-10-17",
  "Id": "IamPolicyAutopilotReviewed",
  "Statement": [
    {
      "Sid": "ReadBootstrapSecretValues",
      "Effect": "Allow",
      "Action": [
        "secretsmanager:GetSecretValue"
      ],
      "Resource": [
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:rds!db-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/homologacao/database-app-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/producao/database-app-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/homologacao/database-readonly-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/producao/database-readonly-*"
      ]
    },
    {
      "Sid": "WriteReviewedBootstrapSecretValues",
      "Effect": "Allow",
      "Action": [
        "secretsmanager:PutSecretValue"
      ],
      "Resource": [
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/homologacao/database-app-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/producao/database-app-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/homologacao/database-readonly-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/producao/database-readonly-*"
      ]
    }
  ]
}
