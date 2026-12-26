mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
      arn        = "arn:aws:iam::123456789012:root"
      user_id    = "123456789012"
    }
  }

  mock_data "aws_region" {
    defaults = {
      name = "us-east-1"
    }
  }
}

mock_provider "tls" {
  mock_data "tls_certificate" {
    defaults = {
      certificates = [
        {
          sha1_fingerprint = "9e99a48a9960b14926bb7f3b02e22da2b0ab7280"
        }
      ]
    }
  }
}

variables {
  name_prefix        = "fintech"
  environment        = "prod"
  availability_zones = ["us-east-1a", "us-east-1b"]
  allowed_bedrock_model_arns = [
    "arn:aws:bedrock:us-east-1::foundation-model/anthropic.claude-sonnet-5-6"
  ]
}

run "root_composition_plan" {
  command = plan

  assert {
    condition     = output.cluster_name == "fintech-prod-eks"
    error_message = "Expected default cluster_name to equal fintech-prod-eks."
  }

  assert {
    condition     = length(output.private_subnet_ids) == 2
    error_message = "Expected 2 private subnets matching availability_zones."
  }
}

run "kms_audit_security_defaults" {
  command = plan

  module {
    source = "./modules/kms-audit"
  }

  variables {
    name_prefix = "fintech-prod"
  }

  assert {
    condition     = aws_kms_key.this.enable_key_rotation == true
    error_message = "KMS automatic key rotation must be enabled by default."
  }

  assert {
    condition     = aws_kms_key.this.deletion_window_in_days == 30
    error_message = "KMS deletion window should default to 30 days."
  }

  assert {
    condition     = aws_s3_bucket.audit.object_lock_enabled == true
    error_message = "S3 audit bucket must enforce Object Lock."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.audit.block_public_acls && aws_s3_bucket_public_access_block.audit.block_public_policy && aws_s3_bucket_public_access_block.audit.ignore_public_acls && aws_s3_bucket_public_access_block.audit.restrict_public_buckets
    error_message = "All four S3 Public Access Block flags must be true."
  }

  assert {
    condition     = aws_bedrock_model_invocation_logging_configuration.this[0].logging_config.text_data_delivery_enabled == false
    error_message = "text_data_delivery_enabled must default to false to avoid raw prompt/PII leakage."
  }

  assert {
    condition     = aws_bedrock_model_invocation_logging_configuration.this[0].logging_config.image_data_delivery_enabled == false
    error_message = "image_data_delivery_enabled must default to false."
  }

  assert {
    condition     = aws_bedrock_model_invocation_logging_configuration.this[0].logging_config.embedding_data_delivery_enabled == false
    error_message = "embedding_data_delivery_enabled must default to false."
  }

  assert {
    condition     = aws_s3_bucket_lifecycle_configuration.audit.rule[0].status == "Enabled" && anytrue([for t in aws_s3_bucket_lifecycle_configuration.audit.rule[0].transition : t.days == 90 && t.storage_class == "GLACIER_IR"])
    error_message = "Audit bucket lifecycle rule must transition logs to GLACIER_IR after 90 days."
  }
}

run "vpc_privatelink_zero_egress" {
  command = plan

  module {
    source = "./modules/vpc-privatelink"
  }

  variables {
    name_prefix        = "fintech-prod"
    cluster_name       = "fintech-prod-eks"
    availability_zones = ["us-east-1a", "us-east-1b"]
    kms_key_arn        = "arn:aws:kms:us-east-1:123456789012:key/11111111-2222-3333-4444-555555555555"
  }

  assert {
    condition     = aws_vpc.this.enable_dns_support == true && aws_vpc.this.enable_dns_hostnames == true
    error_message = "PrivateLink DNS resolution requires both enable_dns_support and enable_dns_hostnames."
  }

  assert {
    condition     = length(aws_vpc_endpoint.interface) == 9
    error_message = "Expected 9 Interface VPC Endpoints when enable_eks_node_endpoints is true."
  }

  assert {
    condition     = alltrue([for ep in values(aws_vpc_endpoint.interface) : ep.private_dns_enabled == true && ep.vpc_endpoint_type == "Interface"])
    error_message = "All Interface VPC Endpoints must enable private_dns_enabled."
  }

  assert {
    condition     = aws_vpc_endpoint.s3.vpc_endpoint_type == "Gateway"
    error_message = "S3 VPC Endpoint must use Gateway type."
  }

  assert {
    condition     = jsondecode(aws_vpc_endpoint.s3.policy).Statement[0].Condition.StringEquals["aws:ResourceAccount"] == "123456789012" && jsondecode(aws_vpc_endpoint.s3.policy).Statement[0].Condition.StringEquals["aws:PrincipalAccount"] == "123456789012"
    error_message = "S3 Gateway Endpoint policy must enforce aws:ResourceAccount and aws:PrincipalAccount."
  }

  assert {
    condition     = contains(jsondecode(aws_vpc_endpoint.s3.policy).Statement[1].Resource, "arn:aws:s3:::prod-us-east-1-starport-layer-bucket/*")
    error_message = "S3 Gateway Endpoint policy must allow read access to regional AWS ECR starport layer bucket."
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.vpce_https.from_port == 443 && aws_vpc_security_group_ingress_rule.vpce_https.to_port == 443
    error_message = "Interface VPC Endpoint security group must allow TCP 443 only."
  }
}

run "vpc_privatelink_minimal_endpoints" {
  command = plan

  module {
    source = "./modules/vpc-privatelink"
  }

  variables {
    name_prefix               = "fintech-prod"
    cluster_name              = "fintech-prod-eks"
    availability_zones        = ["us-east-1a", "us-east-1b"]
    kms_key_arn               = "arn:aws:kms:us-east-1:123456789012:key/11111111-2222-3333-4444-555555555555"
    enable_eks_node_endpoints = false
  }

  assert {
    condition     = length(aws_vpc_endpoint.interface) == 4
    error_message = "Expected 4 Interface VPC Endpoints when enable_eks_node_endpoints is false."
  }
}

run "eks_irsa_fail_closed_and_no_wildcards" {
  command = plan

  module {
    source = "./modules/eks-irsa-bedrock"
  }

  variables {
    cluster_name    = "fintech-prod-eks"
    vpc_id          = "vpc-0123456789abcdef0"
    vpc_cidr        = "10.40.0.0/16"
    subnet_ids      = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
    kms_key_arn     = "arn:aws:kms:us-east-1:123456789012:key/11111111-2222-3333-4444-555555555555"
    guardrail_arn   = "arn:aws:bedrock:us-east-1:123456789012:guardrail/gr1234567890"
    source_vpce_ids = ["vpce-0123456789abcdef0"]
    allowed_bedrock_model_arns = [
      "arn:aws:bedrock:us-east-1::foundation-model/anthropic.claude-sonnet-5-6"
    ]
  }

  assert {
    condition     = aws_eks_cluster.this.version == "1.37"
    error_message = "The default Kubernetes version must be 1.37."
  }

  assert {
    condition     = aws_eks_cluster.this.vpc_config[0].endpoint_public_access == false
    error_message = "EKS public API endpoint must be disabled by default."
  }

  assert {
    condition     = aws_eks_cluster.this.vpc_config[0].endpoint_private_access == true
    error_message = "EKS private API endpoint must be enabled."
  }

  assert {
    condition     = length(aws_eks_cluster.this.enabled_cluster_log_types) == 5
    error_message = "All 5 EKS control plane log types must be enabled."
  }

  assert {
    condition     = contains(aws_eks_cluster.this.encryption_config[0].resources, "secrets")
    error_message = "Kubernetes secrets envelope encryption must be enabled."
  }

  assert {
    condition     = aws_eks_cluster.this.access_config[0].authentication_mode == "API" && aws_eks_cluster.this.access_config[0].bootstrap_cluster_creator_admin_permissions == false
    error_message = "EKS cluster must default to API authentication mode with bootstrap_cluster_creator_admin_permissions disabled."
  }

  assert {
    condition     = aws_iam_role_policy.cluster_kms.name == "eks-cluster-kms-envelope" && contains(jsondecode(aws_iam_role_policy.cluster_kms.policy).Statement[0].Action, "kms:Encrypt") && jsondecode(aws_iam_role_policy.cluster_kms.policy).Statement[1].Condition.Bool["kms:GrantIsForAWSResource"] == "true"
    error_message = "EKS cluster role must include cluster_kms inline policy with CreateGrant GrantIsForAWSResource condition."
  }

  assert {
    condition     = !contains(flatten([for s in jsondecode(aws_iam_policy.bedrock_workload.policy).Statement : s.Resource]), "*")
    error_message = "Bedrock IRSA IAM policy must never contain wildcard * resources."
  }

  assert {
    condition     = jsondecode(aws_iam_policy.bedrock_workload.policy).Statement[0].Condition.StringEquals["aws:SourceVpce"][0] == "vpce-0123456789abcdef0"
    error_message = "Bedrock model invocation statement must enforce aws:SourceVpce when endpoint IDs are provided."
  }

  assert {
    condition     = one([for s in jsondecode(aws_iam_policy.bedrock_workload.policy).Statement : s if s.Sid == "UseCustomerManagedBedrockKey"]).Condition.StringEquals["kms:ViaService"] == "bedrock.us-east-1.amazonaws.com"
    error_message = "Bedrock IRSA KMS statement must restrict usage via kms:ViaService to the regional Bedrock service."
  }
}

run "bedrock_guardrail_defaults" {
  command = plan

  module {
    source = "./modules/bedrock-guardrail"
  }

  variables {
    guardrail_name = "fintech-prod-guardrail"
    kms_key_arn    = "arn:aws:kms:us-east-1:123456789012:key/11111111-2222-3333-4444-555555555555"
  }

  assert {
    condition     = anytrue([for f in aws_bedrock_guardrail.this.content_policy_config[0].filters_config : f.type == "PROMPT_ATTACK" && f.input_strength == "HIGH"])
    error_message = "Guardrail must enable HIGH input strength PROMPT_ATTACK filtering."
  }

  assert {
    condition     = anytrue([for p in aws_bedrock_guardrail.this.sensitive_information_policy_config[0].pii_entities_config : p.type == "CREDIT_DEBIT_CARD_NUMBER" && p.action == "BLOCK"])
    error_message = "Guardrail must BLOCK CREDIT_DEBIT_CARD_NUMBER entities by default."
  }

  assert {
    condition     = can(regex("create_before_destroy\\s*=\\s*true", file("${path.module}/main.tf"))) && can(regex("replace_triggered_by\\s*=\\s*\\[aws_bedrock_guardrail\\.this\\]", file("${path.module}/main.tf")))
    error_message = "aws_bedrock_guardrail_version must configure create_before_destroy and replace_triggered_by on aws_bedrock_guardrail.this."
  }
}

run "reject_wildcard_bedrock_model_arn" {
  command = plan

  variables {
    allowed_bedrock_model_arns = ["*"]
  }

  expect_failures = [
    var.allowed_bedrock_model_arns
  ]
}

run "reject_single_availability_zone" {
  command = plan

  variables {
    availability_zones = ["us-east-1a"]
  }

  expect_failures = [
    var.availability_zones
  ]
}

run "reject_short_log_retention" {
  command = plan

  variables {
    log_retention_days = 30
  }

  expect_failures = [
    var.log_retention_days
  ]
}

run "reject_short_object_lock_retention" {
  command = plan

  variables {
    object_lock_retention_days = 7
  }

  expect_failures = [
    var.object_lock_retention_days
  ]
}

run "reject_invalid_kms_deletion_window" {
  command = plan

  variables {
    kms_deletion_window_in_days = 3
  }

  expect_failures = [
    var.kms_deletion_window_in_days
  ]
}

run "reject_invalid_environment" {
  command = plan

  variables {
    environment = "sandbox"
  }

  expect_failures = [
    var.environment
  ]
}

run "reject_wildcard_public_access_cidr" {
  command = plan

  variables {
    public_access_cidrs = ["0.0.0.0/0"]
  }

  expect_failures = [
    var.public_access_cidrs
  ]
}

run "accept_future_kubernetes_version" {
  command = plan

  variables {
    kubernetes_version = "1.42"
  }

  assert {
    condition     = output.cluster_name == "fintech-prod-eks"
    error_message = "A newer Kubernetes minor version must pass the format check."
  }
}

run "reject_kubernetes_patch_version" {
  command = plan

  variables {
    kubernetes_version = "1.37.2"
  }

  expect_failures = [
    var.kubernetes_version
  ]
}

run "reject_kubernetes_version_with_v" {
  command = plan

  variables {
    kubernetes_version = "v1.37"
  }

  expect_failures = [
    var.kubernetes_version
  ]
}

# Passes when the example gives a complete plan, with every variable check and precondition met.
run "example_regulated_fintech_baseline" {
  command = plan

  module {
    source = "./examples/regulated-fintech-baseline"
  }
}
