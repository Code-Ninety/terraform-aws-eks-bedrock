output "kms_key_arn" {
  value       = module.kms_audit.kms_key_arn
  description = "ARN of the customer-managed KMS key encrypting EKS secrets, Guardrails, and audit logs."
}

output "audit_bucket_id" {
  value       = module.kms_audit.audit_bucket_id
  description = "Name of the S3 Object Lock audit bucket."
}

output "audit_bucket_arn" {
  value       = module.kms_audit.audit_bucket_arn
  description = "ARN of the S3 Object Lock audit bucket."
}

output "bedrock_log_group_name" {
  value       = module.kms_audit.bedrock_log_group_name
  description = "CloudWatch log group name for Amazon Bedrock invocation metadata."
}

output "vpc_id" {
  value       = module.vpc_privatelink.vpc_id
  description = "ID of the zero-egress VPC."
}

output "private_subnet_ids" {
  value       = module.vpc_privatelink.private_subnet_ids
  description = "Private subnet IDs provisioned across availability zones."
}

output "bedrock_runtime_endpoint_id" {
  value       = module.vpc_privatelink.bedrock_runtime_endpoint_id
  description = "Interface VPC Endpoint ID for Amazon Bedrock Runtime."
}

output "bedrock_agent_runtime_endpoint_id" {
  value       = module.vpc_privatelink.bedrock_agent_runtime_endpoint_id
  description = "Interface VPC Endpoint ID for Amazon Bedrock Agent Runtime."
}

output "s3_gateway_endpoint_id" {
  value       = module.vpc_privatelink.s3_gateway_endpoint_id
  description = "Gateway VPC Endpoint ID for Amazon S3."
}

output "interface_endpoint_ids" {
  value       = module.vpc_privatelink.interface_endpoint_ids
  description = "Map of AWS service short names to Interface VPC Endpoint IDs."
}

output "cluster_id" {
  value       = module.eks_irsa_bedrock.cluster_id
  description = "ID of the private Amazon EKS cluster."
}

output "cluster_name" {
  value       = module.eks_irsa_bedrock.cluster_name
  description = "Name of the private Amazon EKS cluster."
}

output "cluster_endpoint" {
  value       = module.eks_irsa_bedrock.cluster_endpoint
  description = "Private Kubernetes API server endpoint."
}

output "cluster_security_group_id" {
  value       = module.eks_irsa_bedrock.cluster_security_group_id
  description = "EKS-managed cluster security group ID created for node-to-control-plane communication."
}

output "cluster_certificate_authority_data" {
  value       = module.eks_irsa_bedrock.cluster_certificate_authority_data
  description = "Base64-encoded certificate authority data for the EKS cluster."
  sensitive   = true
}

output "oidc_provider_arn" {
  value       = module.eks_irsa_bedrock.oidc_provider_arn
  description = "ARN of the EKS IAM OIDC provider."
}

output "bedrock_irsa_role_arn" {
  value       = module.eks_irsa_bedrock.bedrock_irsa_role_arn
  description = "ARN of the least-privilege IAM role bound to the Kubernetes service account."
}

output "guardrail_id" {
  value       = try(module.bedrock_guardrail[0].guardrail_id, null)
  description = "ID of the Amazon Bedrock Guardrail, if enabled."
}

output "guardrail_arn" {
  value       = try(module.bedrock_guardrail[0].guardrail_arn, null)
  description = "ARN of the Amazon Bedrock Guardrail, if enabled."
}

output "guardrail_version" {
  value       = try(module.bedrock_guardrail[0].guardrail_version, null)
  description = "Published immutable version of the Amazon Bedrock Guardrail, if enabled."
}
