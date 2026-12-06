output "cluster_endpoint" {
  value       = module.eks_bedrock.cluster_endpoint
  description = "Private Amazon EKS API server endpoint."
}

output "bedrock_irsa_role_arn" {
  value       = module.eks_bedrock.bedrock_irsa_role_arn
  description = "IAM role ARN to annotate on the payments-ai/kyc-reviewer Kubernetes ServiceAccount."
}

output "guardrail_id" {
  value       = module.eks_bedrock.guardrail_id
  description = "Amazon Bedrock Guardrail identifier."
}

output "guardrail_version" {
  value       = module.eks_bedrock.guardrail_version
  description = "Immutable published Bedrock Guardrail version."
}

output "audit_bucket_id" {
  value       = module.eks_bedrock.audit_bucket_id
  description = "Object Lock-protected S3 audit bucket name."
}

output "bedrock_runtime_endpoint_id" {
  value       = module.eks_bedrock.bedrock_runtime_endpoint_id
  description = "PrivateLink Interface VPC Endpoint ID for Bedrock Runtime."
}
