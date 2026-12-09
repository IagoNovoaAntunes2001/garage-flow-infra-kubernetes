{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ReadSharedDatabaseEndpoint",
      "Effect": "Allow",
      "Action": [
        "rds:DescribeDBInstances"
      ],
      "Resource": "arn:aws:rds:${aws_region}:${project_account_id}:db:garage-flow-shared-postgres"
    },
    {
      "Sid": "ManageApprovedWorkloadAddons",
      "Effect": "Allow",
      "Action": [
        "eks:CreateAddon",
        "eks:UpdateAddon",
        "eks:DescribeAddon"
      ],
      "Resource": [
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/aws-secrets-store-csi-driver-provider/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/vpc-cni/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/coredns/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/kube-proxy/*"
      ]
    },
    {
      "Sid": "ReadApprovedAddonUpdates",
      "Effect": "Allow",
      "Action": "eks:DescribeUpdate",
      "Resource": [
        "arn:aws:eks:${aws_region}:${project_account_id}:cluster/garage-flow-shared",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/aws-secrets-store-csi-driver-provider/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/vpc-cni/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/coredns/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/kube-proxy/*"
      ]
    },
    {
      "Sid": "CreateApprovedPodIdentityAssociation",
      "Effect": "Allow",
      "Action": [
        "eks:CreatePodIdentityAssociation",
        "eks:DescribePodIdentityAssociation",
        "eks:ListPodIdentityAssociations"
      ],
      "Resource": [
        "arn:aws:eks:${aws_region}:${project_account_id}:cluster/garage-flow-shared",
        "arn:aws:eks:${aws_region}:${project_account_id}:podidentityassociation/garage-flow-shared/*"
      ]
    },
    {
      "Sid": "ManageHomologacaoApplicationRoleCreateOnly",
      "Effect": "Allow",
      "Action": [
        "iam:CreateRole",
        "iam:GetRole",
        "iam:TagRole",
        "iam:ListRoleTags",
        "iam:ListAttachedRolePolicies",
        "iam:ListInstanceProfilesForRole",
        "iam:ListRolePolicies",
        "iam:PutRolePolicy",
        "iam:GetRolePolicy"
      ],
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-homologacao-application"
    },
    {
      "Sid": "PassHomologacaoApplicationRoleToPodIdentity",
      "Effect": "Allow",
      "Action": "iam:PassRole",
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-homologacao-application",
      "Condition": {
        "StringEquals": {
          "iam:PassedToService": "pods.eks.amazonaws.com"
        }
      }
    }
  ]
}
