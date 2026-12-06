data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

locals {
  account_id       = data.aws_caller_identity.current.account_id
  oidc_issuer_url  = aws_eks_cluster.this.identity[0].oidc[0].issuer
  oidc_issuer_host = replace(local.oidc_issuer_url, "https://", "")

  vpce_condition = length(var.source_vpce_ids) > 0 ? {
    Condition = {
      StringEquals = {
        "aws:SourceVpce" = var.source_vpce_ids
      }
    }
  } : {}

  model_statement = [
    merge(
      {
        Sid    = "InvokeExplicitBedrockModels"
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream"
        ]
        Resource = var.allowed_bedrock_model_arns
      },
      local.vpce_condition
    )
  ]

  guardrail_statement = var.guardrail_arn != null && var.guardrail_arn != "" ? [
    merge(
      {
        Sid      = "ApplyExplicitBedrockGuardrail"
        Effect   = "Allow"
        Action   = ["bedrock:ApplyGuardrail"]
        Resource = [var.guardrail_arn]
      },
      local.vpce_condition
    )
  ] : []

  knowledge_base_statement = length(var.allowed_knowledge_base_arns) > 0 ? [
    merge(
      {
        Sid      = "RetrieveExplicitKnowledgeBases"
        Effect   = "Allow"
        Action   = ["bedrock:Retrieve"]
        Resource = var.allowed_knowledge_base_arns
      },
      local.vpce_condition
    )
  ] : []

  kms_statement = [
    {
      Sid    = "UseCustomerManagedBedrockKey"
      Effect = "Allow"
      Action = [
        "kms:Decrypt",
        "kms:GenerateDataKey"
      ]
      Resource = [var.kms_key_arn]
      Condition = {
        StringEquals = {
          "kms:ViaService" = "bedrock.${data.aws_region.current.name}.amazonaws.com"
        }
      }
    }
  ]

  bedrock_policy_json = jsonencode({
    Version   = "2012-10-17"
    Statement = concat(local.model_statement, local.guardrail_statement, local.knowledge_base_statement, local.kms_statement)
  })
}

resource "aws_iam_role" "cluster" {
  name_prefix = "${var.cluster_name}-eks-cluster-"
  tags        = var.tags

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = local.account_id
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "cluster_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.cluster.name
}

resource "aws_iam_role_policy_attachment" "cluster_vpc_controller" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSVPCResourceController"
  role       = aws_iam_role.cluster.name
}

resource "aws_iam_role_policy" "cluster_kms" {
  name = "eks-cluster-kms-envelope"
  role = aws_iam_role.cluster.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowEKSClusterKMSKeyUsage"
        Effect = "Allow"
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:ListGrants",
          "kms:DescribeKey"
        ]
        Resource = [var.kms_key_arn]
      },
      {
        Sid    = "AllowEKSClusterKMSCreateGrant"
        Effect = "Allow"
        Action = [
          "kms:CreateGrant"
        ]
        Resource = [var.kms_key_arn]
        Condition = {
          Bool = {
            "kms:GrantIsForAWSResource" = "true"
          }
        }
      }
    ]
  })
}

resource "aws_security_group" "cluster" {
  name_prefix = "${var.cluster_name}-eks-cp-"
  description = "Restrict EKS control plane API access to the private VPC CIDR"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-eks-control-plane-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "cluster_https" {
  security_group_id = aws_security_group.cluster.id
  description       = "Allow Kubernetes API traffic from inside the VPC"
  cidr_ipv4         = var.vpc_cidr
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  tags              = var.tags
}

resource "aws_cloudwatch_log_group" "eks" {
  name              = "/aws/eks/${var.cluster_name}/cluster"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.kms_key_arn
  tags              = var.tags
}

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  version  = var.kubernetes_version
  role_arn = aws_iam_role.cluster.arn

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  access_config {
    authentication_mode                         = var.authentication_mode
    bootstrap_cluster_creator_admin_permissions = var.bootstrap_cluster_creator_admin_permissions
  }

  vpc_config {
    subnet_ids              = var.subnet_ids
    security_group_ids      = [aws_security_group.cluster.id]
    endpoint_private_access = true
    endpoint_public_access  = var.endpoint_public_access
    public_access_cidrs     = var.endpoint_public_access ? var.public_access_cidrs : null
  }

  encryption_config {
    provider {
      key_arn = var.kms_key_arn
    }
    resources = ["secrets"]
  }

  tags = var.tags

  lifecycle {
    precondition {
      condition     = !var.endpoint_public_access || length(var.public_access_cidrs) > 0
      error_message = "When endpoint_public_access is enabled, public_access_cidrs must specify at least one explicit CIDR block."
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.cluster_policy,
    aws_iam_role_policy_attachment.cluster_vpc_controller,
    aws_iam_role_policy.cluster_kms,
    aws_cloudwatch_log_group.eks
  ]
}

data "tls_certificate" "eks" {
  url = local.oidc_issuer_url
}

resource "aws_iam_openid_connect_provider" "eks" {
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks.certificates[0].sha1_fingerprint]
  url             = local.oidc_issuer_url
  tags            = var.tags
}

resource "aws_iam_role" "bedrock_workload" {
  name_prefix = "${var.cluster_name}-bedrock-irsa-"
  tags        = var.tags

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.eks.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${local.oidc_issuer_host}:aud" = "sts.amazonaws.com"
            "${local.oidc_issuer_host}:sub" = "system:serviceaccount:${var.workload_namespace}:${var.workload_service_account}"
          }
        }
      }
    ]
  })
}

resource "aws_iam_policy" "bedrock_workload" {
  name_prefix = "${var.cluster_name}-bedrock-least-priv-"
  description = "Least-privilege Bedrock policy scoped to explicit models, guardrails, knowledge bases, and VPC endpoints"
  policy      = local.bedrock_policy_json
  tags        = var.tags
}

resource "aws_iam_role_policy_attachment" "bedrock_workload" {
  policy_arn = aws_iam_policy.bedrock_workload.arn
  role       = aws_iam_role.bedrock_workload.name
}
