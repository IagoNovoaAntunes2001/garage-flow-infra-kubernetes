{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "UploadDeployBundle",
      "Effect": "Allow",
      "Action": [
        "s3:PutObject",
        "s3:GetObject"
      ],
      "Resource": "arn:aws:s3:::garage-flow-deploy-artifacts-${project_account_id}-${aws_region}/bundles/*"
    },
    {
      "Sid": "ListDeployBucket",
      "Effect": "Allow",
      "Action": [
        "s3:GetBucketLocation",
        "s3:ListBucket"
      ],
      "Resource": "arn:aws:s3:::garage-flow-deploy-artifacts-${project_account_id}-${aws_region}"
    },
    {
      "Sid": "RunAppDeployBuild",
      "Effect": "Allow",
      "Action": [
        "codebuild:StartBuild",
        "codebuild:BatchGetBuilds"
      ],
      "Resource": "arn:aws:codebuild:${aws_region}:${project_account_id}:project/garage-flow-shared-app-deploy"
    },
    {
      "Sid": "ReadDeployBuildLogs",
      "Effect": "Allow",
      "Action": [
        "logs:GetLogEvents"
      ],
      "Resource": "arn:aws:logs:${aws_region}:${project_account_id}:log-group:/aws/codebuild/garage-flow-shared-app-deploy:*"
    },
    {
      "Sid": "ManageDeployArtifactBucket",
      "Effect": "Allow",
      "Action": [
        "s3:CreateBucket",
        "s3:GetBucketAcl",
        "s3:GetBucketCORS",
        "s3:GetBucketLogging",
        "s3:GetBucketObjectLockConfiguration",
        "s3:GetBucketOwnershipControls",
        "s3:GetBucketPolicy",
        "s3:GetBucketPublicAccessBlock",
        "s3:GetBucketRequestPayment",
        "s3:GetBucketTagging",
        "s3:GetBucketVersioning",
        "s3:GetBucketWebsite",
        "s3:GetAccelerateConfiguration",
        "s3:GetEncryptionConfiguration",
        "s3:GetLifecycleConfiguration",
        "s3:GetReplicationConfiguration",
        "s3:PutBucketPolicy",
        "s3:PutBucketPublicAccessBlock",
        "s3:PutBucketTagging",
        "s3:PutEncryptionConfiguration",
        "s3:PutLifecycleConfiguration"
      ],
      "Resource": "arn:aws:s3:::garage-flow-deploy-artifacts-${project_account_id}-${aws_region}"
    },
    {
      "Sid": "ManageDeployRunnerRole",
      "Effect": "Allow",
      "Action": [
        "iam:CreateRole",
        "iam:GetRole",
        "iam:GetRolePolicy",
        "iam:ListAttachedRolePolicies",
        "iam:ListRolePolicies",
        "iam:ListRoleTags",
        "iam:PutRolePolicy",
        "iam:TagRole",
        "iam:UpdateAssumeRolePolicy"
      ],
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-shared-app-deploy"
    },
    {
      "Sid": "PassDeployRunnerRoleToCodeBuild",
      "Effect": "Allow",
      "Action": "iam:PassRole",
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-shared-app-deploy",
      "Condition": {
        "StringEquals": {
          "iam:PassedToService": "codebuild.amazonaws.com"
        }
      }
    },
    {
      "Sid": "ManageDeployRunnerProject",
      "Effect": "Allow",
      "Action": [
        "codebuild:CreateProject",
        "codebuild:UpdateProject",
        "codebuild:BatchGetProjects"
      ],
      "Resource": "arn:aws:codebuild:${aws_region}:${project_account_id}:project/garage-flow-shared-app-deploy"
    },
    {
      "Sid": "ManageDeployRunnerLogGroup",
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogGroup",
        "logs:ListTagsForResource",
        "logs:PutRetentionPolicy",
        "logs:TagResource"
      ],
      "Resource": "arn:aws:logs:${aws_region}:${project_account_id}:log-group:/aws/codebuild/garage-flow-shared-app-deploy*"
    },
    {
      "Sid": "ManageDeployRunnerAccessEntry",
      "Effect": "Allow",
      "Action": [
        "eks:CreateAccessEntry",
        "eks:DescribeAccessEntry",
        "eks:AssociateAccessPolicy",
        "eks:ListAssociatedAccessPolicies",
        "eks:UpdateAccessEntry",
        "eks:TagResource"
      ],
      "Resource": [
        "arn:aws:eks:${aws_region}:${project_account_id}:cluster/garage-flow-shared",
        "arn:aws:eks:${aws_region}:${project_account_id}:access-entry/garage-flow-shared/role/${project_account_id}/garage-flow-shared-app-deploy/*"
      ]
    },
    {
      "Sid": "UpdateApplicationNodeGroupVersion",
      "Effect": "Allow",
      "Action": [
        "eks:UpdateNodegroupVersion",
        "eks:DescribeUpdate"
      ],
      "Resource": [
        "arn:aws:eks:${aws_region}:${project_account_id}:nodegroup/garage-flow-shared/application-*/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:cluster/garage-flow-shared"
      ]
    },
    {
      "Sid": "ManageProducaoApplicationRoleCreateOnly",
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
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-producao-application"
    },
    {
      "Sid": "PassProducaoApplicationRoleToPodIdentity",
      "Effect": "Allow",
      "Action": "iam:PassRole",
      "Resource": "arn:aws:iam::${project_account_id}:role/garage-flow-producao-application",
      "Condition": {
        "StringEquals": {
          "iam:PassedToService": "pods.eks.amazonaws.com"
        }
      }
    }
  ]
}
