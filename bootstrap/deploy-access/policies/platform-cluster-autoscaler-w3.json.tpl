{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ManageClusterAutoscalerRoleCreateUpdate",
      "Effect": "Allow",
      "Action": [
        "iam:CreateRole",
        "iam:GetRole",
        "iam:UpdateRole",
        "iam:UpdateAssumeRolePolicy",
        "iam:TagRole",
        "iam:UntagRole",
        "iam:ListRoleTags",
        "iam:ListAttachedRolePolicies",
        "iam:ListInstanceProfilesForRole",
        "iam:ListRolePolicies",
        "iam:PutRolePolicy",
        "iam:GetRolePolicy"
      ],
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-shared-cluster-autoscaler"
    },
    {
      "Sid": "PassClusterAutoscalerRoleToPodIdentity",
      "Effect": "Allow",
      "Action": "iam:PassRole",
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-shared-cluster-autoscaler",
      "Condition": {
        "StringEquals": {
          "iam:PassedToService": "pods.eks.amazonaws.com"
        }
      }
    },
    {
      "Sid": "ManageClusterAutoscalerPodIdentityAssociation",
      "Effect": "Allow",
      "Action": [
        "eks:CreatePodIdentityAssociation",
        "eks:DescribePodIdentityAssociation",
        "eks:ListPodIdentityAssociations",
        "eks:UpdatePodIdentityAssociation"
      ],
      "Resource": [
        "arn:aws:eks:${aws_region}:${project_account_id}:cluster/garage-flow-shared",
        "arn:aws:eks:${aws_region}:${project_account_id}:podidentityassociation/garage-flow-shared/*"
      ]
    },
    {
      "Sid": "TagClusterAutoscalerPodIdentityAssociation",
      "Effect": "Allow",
      "Action": [
        "eks:ListTagsForResource",
        "eks:TagResource",
        "eks:UntagResource"
      ],
      "Resource": "arn:aws:eks:${aws_region}:${project_account_id}:podidentityassociation/garage-flow-shared/*"
    }
  ]
}
