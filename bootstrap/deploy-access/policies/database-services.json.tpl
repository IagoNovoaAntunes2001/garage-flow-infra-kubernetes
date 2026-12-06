{
  "Version": "2012-10-17",
  "Id": "IamPolicyAutopilotReviewed",
  "Statement": [
    {
      "Sid": "CreateDatabaseSecurityGroup",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateSecurityGroup"
      ],
      "Resource": [
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:vpc/*"
      ]
    },
    {
      "Sid": "RemoveDefaultSecurityGroupEgress",
      "Effect": "Allow",
      "Action": [
        "ec2:RevokeSecurityGroupEgress"
      ],
      "Resource": [
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group/*"
      ]
    },
    {
      "Sid": "AuthorizeDatabaseIngressFromEksNodes",
      "Effect": "Allow",
      "Action": [
        "ec2:AuthorizeSecurityGroupIngress"
      ],
      "Resource": [
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group-rule/*"
      ]
    },
    {
      "Sid": "TagDatabaseNetworkResourcesOnCreate",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateTags"
      ],
      "Resource": [
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group-rule/*"
      ]
    },
    {
      "Sid": "ReadDatabaseNetworkConfiguration",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeAccountAttributes",
        "ec2:DescribeAvailabilityZones",
        "ec2:DescribeInternetGateways",
        "ec2:DescribeSecurityGroupRules",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeSubnets",
        "ec2:DescribeTags",
        "ec2:DescribeVpcAttribute",
        "ec2:DescribeVpcs"
      ],
      "Resource": [
        "*"
      ]
    },
    {
      "Sid": "CreateAndReadReviewedPostgresInstance",
      "Effect": "Allow",
      "Action": [
        "rds:AddTagsToResource",
        "rds:CreateDBInstance",
        "rds:CreateDBParameterGroup",
        "rds:CreateDBSubnetGroup",
        "rds:DescribeDBParameterGroups",
        "rds:DescribeDBParameters",
        "rds:DescribeDBSubnetGroups",
        "rds:ListTagsForResource",
        "rds:ModifyDBParameterGroup"
      ],
      "Resource": [
        "arn:aws:rds:${aws_region}:${project_account_id}:db:garage-flow-shared-postgres",
        "arn:aws:rds:${aws_region}:${project_account_id}:pg:garage-flow-shared-postgres16-tls",
        "arn:aws:rds:${aws_region}:${project_account_id}:subgrp:garage-flow-shared-database"
      ]
    },
    {
      "Sid": "ReadDatabaseInstancesForTerraformRefresh",
      "Effect": "Allow",
      "Action": [
        "rds:DescribeDBInstances"
      ],
      "Resource": [
        "arn:aws:rds:${aws_region}:${project_account_id}:db:*"
      ]
    },
    {
      "Sid": "CreateAndReadReviewedSecretContainers",
      "Effect": "Allow",
      "Action": [
        "secretsmanager:CreateSecret",
        "secretsmanager:DescribeSecret",
        "secretsmanager:GetResourcePolicy",
        "secretsmanager:TagResource"
      ],
      "Resource": [
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/homologacao/database-app-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/producao/database-app-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/homologacao/database-readonly-*",
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:garage-flow/producao/database-readonly-*"
      ]
    },
    {
      "Sid": "AllowRdsManagedMasterSecretCreation",
      "Effect": "Allow",
      "Action": [
        "secretsmanager:CreateSecret",
        "secretsmanager:TagResource"
      ],
      "Resource": [
        "arn:aws:secretsmanager:${aws_region}:${project_account_id}:secret:rds!db-*"
      ]
    },
    {
      "Sid": "DescribeSecretsManagerEncryptionKey",
      "Effect": "Allow",
      "Action": [
        "kms:DescribeKey"
      ],
      "Resource": [
        "arn:aws:kms:${aws_region}:${project_account_id}:key/*"
      ]
    }
  ]
}
