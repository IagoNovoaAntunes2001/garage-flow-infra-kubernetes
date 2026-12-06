{
  "Id": "IamPolicyAutopilot",
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "apigateway:DELETE",
        "apigateway:GET",
        "apigateway:PATCH",
        "apigateway:POST",
        "apigateway:PUT"
      ],
      "Resource": [
        "*"
      ]
    },
    {
      "Sid": "TagApiGatewayVpcLinksAndStagesDuringCreate",
      "Effect": "Allow",
      "Action": [
        "apigateway:TagResource"
      ],
      "Resource": [
        "arn:aws:apigateway:${aws_region}::/vpclinks",
        "arn:aws:apigateway:${aws_region}::/vpclinks/*",
        "arn:aws:apigateway:${aws_region}::/apis/*/stages",
        "arn:aws:apigateway:${aws_region}::/apis/*/stages/*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "autoscaling:AttachLoadBalancerTargetGroups",
        "autoscaling:AttachLoadBalancers"
      ],
      "Resource": [
        "arn:aws:autoscaling:${aws_region}:${project_account_id}:autoScalingGroup:*:autoScalingGroupName/*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "autoscaling:DescribeAutoScalingGroups"
      ],
      "Resource": [
        "*"
      ]
    },
    {
      "Sid": "ReadVpcSecurityGroupsForLoadBalancer",
      "Effect": "Allow",
      "Action": [
        "ec2:GetSecurityGroupsForVpc"
      ],
      "Resource": [
        "arn:aws:ec2:${aws_region}:${project_account_id}:vpc/*"
      ]
    },
    {
      "Sid": "RunInstancesForEksManagedNodes",
      "Effect": "Allow",
      "Action": [
        "ec2:RunInstances"
      ],
      "Resource": [
        "arn:aws:ec2:${aws_region}::image/ami-*",
        "arn:aws:ec2:${aws_region}::snapshot/snap-*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:*/*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "ec2:AcceptVpcEndpointConnections",
        "ec2:AllocateAddress",
        "ec2:AssociateAddress",
        "ec2:AssociateSubnetCidrBlock",
        "ec2:AttachInternetGateway",
        "ec2:AuthorizeSecurityGroupEgress",
        "ec2:AuthorizeSecurityGroupIngress",
        "ec2:CreateInternetGateway",
        "ec2:CreateLaunchTemplate",
        "ec2:CreateNatGateway",
        "ec2:CreateNetworkAclEntry",
        "ec2:CreateRoute",
        "ec2:CreateRouteTable",
        "ec2:CreateSecurityGroup",
        "ec2:CreateSubnet",
        "ec2:CreateVpc",
        "ec2:DeleteNetworkAclEntry",
        "ec2:DeleteRoute",
        "ec2:DescribeVpcAttribute",
        "ec2:DisableVgwRoutePropagation",
        "ec2:DisassociateSubnetCidrBlock",
        "ec2:EnableVgwRoutePropagation",
        "ec2:ModifySubnetAttribute",
        "ec2:ModifyVpcAttribute",
        "ec2:ReplaceNetworkAclAssociation",
        "ec2:RevokeSecurityGroupEgress",
        "ec2:RevokeSecurityGroupIngress"
      ],
      "Resource": [
        "arn:aws:ec2::${project_account_id}:ipam-pool/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:elastic-ip/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:instance/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:internet-gateway/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:ipv4pool-ec2/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:ipv6pool-ec2/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:launch-template/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:natgateway/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:network-acl/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:network-interface/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:route-table/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group-rule/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:security-group/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:subnet/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:vpc-endpoint-service/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:vpc/*",
        "arn:aws:ec2:${aws_region}:${project_account_id}:vpn-gateway/*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "ec2:AssociateRouteTable",
        "ec2:CreateTags",
        "ec2:CreateVpcEndpoint",
        "ec2:DeleteTags",
        "ec2:DescribeAddresses",
        "ec2:DescribeAddressesAttribute",
        "ec2:DescribeAvailabilityZones",
        "ec2:DescribeImages",
        "ec2:DescribeInstanceTypes",
        "ec2:DescribeInternetGateways",
        "ec2:DescribeKeyPairs",
        "ec2:DescribeLaunchTemplateVersions",
        "ec2:DescribeLaunchTemplates",
        "ec2:DescribeNatGateways",
        "ec2:DescribeNetworkAcls",
        "ec2:DescribeNetworkInterfaces",
        "ec2:DescribePrefixLists",
        "ec2:DescribeRouteTables",
        "ec2:DescribeSecurityGroupRules",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeSnapshots",
        "ec2:DescribeSubnets",
        "ec2:DescribeTags",
        "ec2:DescribeVpcEndpointServiceConfigurations",
        "ec2:DescribeVpcEndpoints",
        "ec2:DescribeVpcs"
      ],
      "Resource": [
        "*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "ecr:CreateRepository",
        "ecr:DescribeRepositories",
        "ecr:ListTagsForResource",
        "ecr:TagResource",
        "ecr:UntagResource"
      ],
      "Resource": [
        "arn:aws:ecr:${aws_region}:${project_account_id}:repository/garage-flow-shared"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "eks:AssociateAccessPolicy",
        "eks:CreateAccessEntry",
        "eks:CreateAddon",
        "eks:CreateNodegroup",
        "eks:DescribeAccessEntry",
        "eks:DescribeAddon",
        "eks:DescribeCluster",
        "eks:DescribeNodegroup",
        "eks:DescribePodIdentityAssociation",
        "eks:ListAssociatedAccessPolicies"
      ],
      "Resource": [
        "arn:aws:eks:${aws_region}:${project_account_id}:access-entry/garage-flow-shared/*/*/*/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/coredns/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/eks-pod-identity-agent/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/kube-proxy/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/metrics-server/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:addon/garage-flow-shared/vpc-cni/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:cluster/garage-flow-shared",
        "arn:aws:eks:${aws_region}:${project_account_id}:nodegroup/garage-flow-shared/*/*",
        "arn:aws:eks:${aws_region}:${project_account_id}:podidentityassociation/garage-flow-shared/*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "eks:CreateCluster",
        "eks:DescribeAddonVersions",
        "eks:ListTagsForResource",
        "eks:TagResource",
        "eks:UntagResource"
      ],
      "Resource": [
        "*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "elasticloadbalancing:AddTags",
        "elasticloadbalancing:DescribeCapacityReservation",
        "elasticloadbalancing:DescribeListenerAttributes",
        "elasticloadbalancing:DescribeListeners",
        "elasticloadbalancing:DescribeLoadBalancerAttributes",
        "elasticloadbalancing:DescribeLoadBalancers",
        "elasticloadbalancing:DescribeTags",
        "elasticloadbalancing:DescribeTargetGroupAttributes",
        "elasticloadbalancing:DescribeTargetGroups",
        "elasticloadbalancing:RemoveTags"
      ],
      "Resource": [
        "*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "elasticloadbalancing:CreateListener",
        "elasticloadbalancing:ModifyCapacityReservation",
        "elasticloadbalancing:ModifyIpPools",
        "elasticloadbalancing:SetIpAddressType",
        "elasticloadbalancing:SetSecurityGroups",
        "elasticloadbalancing:SetSubnets"
      ],
      "Resource": [
        "arn:aws:elasticloadbalancing:${aws_region}:${project_account_id}:loadbalancer/app/*/*",
        "arn:aws:elasticloadbalancing:${aws_region}:${project_account_id}:loadbalancer/gwy/*/*",
        "arn:aws:elasticloadbalancing:${aws_region}:${project_account_id}:loadbalancer/net/*/*"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "elasticloadbalancing:CreateLoadBalancer",
        "elasticloadbalancing:CreateTargetGroup",
        "elasticloadbalancing:ModifyListenerAttributes",
        "elasticloadbalancing:ModifyLoadBalancerAttributes",
        "elasticloadbalancing:ModifyTargetGroupAttributes"
      ],
      "Resource": [
        "arn:aws:elasticloadbalancing:${aws_region}:${project_account_id}:listener/app/*/*/*",
        "arn:aws:elasticloadbalancing:${aws_region}:${project_account_id}:listener/gwy/*/*/*",
        "arn:aws:elasticloadbalancing:${aws_region}:${project_account_id}:listener/net/*/*/*",
        "arn:aws:elasticloadbalancing:${aws_region}:${project_account_id}:loadbalancer/*",
        "arn:aws:elasticloadbalancing:${aws_region}:${project_account_id}:targetgroup/*/*"
      ]
    },
    {
      "Sid": "ReadEksOptimizedAmiPublicParameters",
      "Effect": "Allow",
      "Action": [
        "ssm:GetParameter"
      ],
      "Resource": [
        "arn:aws:ssm:${aws_region}::parameter/aws/service/eks/optimized-ami/*"
      ]
    }
  ]
}
