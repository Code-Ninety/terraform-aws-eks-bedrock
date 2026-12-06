locals {
  cluster_name   = coalesce(var.cluster_name, "${var.name_prefix}-${var.environment}-eks")
  guardrail_name = coalesce(var.guardrail_name, "${var.name_prefix}-${var.environment}-guardrail")

  common_tags = merge(
    {
      ManagedBy   = "Terraform"
      Environment = var.environment
    },
    var.tags
  )
}

module "kms_audit" {
  source = "./modules/kms-audit"

  name_prefix                     = "${var.name_prefix}-${var.environment}"
  kms_deletion_window_in_days     = var.kms_deletion_window_in_days
  object_lock_mode                = var.object_lock_mode
  object_lock_retention_days      = var.object_lock_retention_days
  log_retention_days              = var.log_retention_days
  enable_invocation_logging       = var.enable_invocation_logging
  text_data_delivery_enabled      = var.text_data_delivery_enabled
  image_data_delivery_enabled     = var.image_data_delivery_enabled
  embedding_data_delivery_enabled = var.embedding_data_delivery_enabled
  audit_bucket_force_destroy      = var.audit_bucket_force_destroy
  tags                            = local.common_tags
}

module "vpc_privatelink" {
  source = "./modules/vpc-privatelink"

  name_prefix               = "${var.name_prefix}-${var.environment}"
  cluster_name              = local.cluster_name
  vpc_cidr                  = var.vpc_cidr
  availability_zones        = var.availability_zones
  kms_key_arn               = module.kms_audit.kms_key_arn
  log_retention_days        = var.log_retention_days
  enable_eks_node_endpoints = var.enable_eks_node_endpoints
  tags                      = local.common_tags
}

module "bedrock_guardrail" {
  count  = var.enable_bedrock_guardrail ? 1 : 0
  source = "./modules/bedrock-guardrail"

  guardrail_name       = local.guardrail_name
  kms_key_arn          = module.kms_audit.kms_key_arn
  custom_regex_filters = var.guardrail_custom_regex_filters
  denied_topics        = var.guardrail_denied_topics
  tags                 = local.common_tags
}

module "eks_irsa_bedrock" {
  source = "./modules/eks-irsa-bedrock"

  cluster_name                                = local.cluster_name
  kubernetes_version                          = var.kubernetes_version
  vpc_id                                      = module.vpc_privatelink.vpc_id
  vpc_cidr                                    = module.vpc_privatelink.vpc_cidr
  subnet_ids                                  = module.vpc_privatelink.private_subnet_ids
  kms_key_arn                                 = module.kms_audit.kms_key_arn
  log_retention_days                          = var.log_retention_days
  endpoint_public_access                      = var.endpoint_public_access
  public_access_cidrs                         = var.public_access_cidrs
  authentication_mode                         = var.authentication_mode
  bootstrap_cluster_creator_admin_permissions = var.bootstrap_cluster_creator_admin_permissions
  workload_namespace                          = var.workload_namespace
  workload_service_account                    = var.workload_service_account
  allowed_bedrock_model_arns                  = var.allowed_bedrock_model_arns
  allowed_knowledge_base_arns                 = var.allowed_knowledge_base_arns
  guardrail_arn                               = var.enable_bedrock_guardrail ? module.bedrock_guardrail[0].guardrail_arn : null
  source_vpce_ids = var.enforce_vpce_source_condition ? [
    module.vpc_privatelink.bedrock_runtime_endpoint_id,
    module.vpc_privatelink.bedrock_agent_runtime_endpoint_id
  ] : []
  tags = local.common_tags
}
