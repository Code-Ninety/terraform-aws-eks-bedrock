output "cluster_id" {
  value       = aws_eks_cluster.this.id
  description = "ID of the private Amazon EKS cluster."
}

output "cluster_name" {
  value       = aws_eks_cluster.this.name
  description = "Name of the private Amazon EKS cluster."
}

output "cluster_arn" {
  value       = aws_eks_cluster.this.arn
  description = "ARN of the private Amazon EKS cluster."
}

output "cluster_endpoint" {
  value       = aws_eks_cluster.this.endpoint
  description = "Private Kubernetes API server endpoint URL."
}

output "cluster_security_group_id" {
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
  description = "EKS-managed cluster security group ID created automatically for node-to-control-plane communication."
}

output "cluster_certificate_authority_data" {
  value       = aws_eks_cluster.this.certificate_authority[0].data
  description = "Base64-encoded certificate authority data for the EKS cluster."
  sensitive   = true
}

output "oidc_provider_arn" {
  value       = aws_iam_openid_connect_provider.eks.arn
  description = "ARN of the IAM OpenID Connect provider for EKS IRSA."
}

output "oidc_issuer_url" {
  value       = local.oidc_issuer_url
  description = "HTTPS OIDC issuer URL of the EKS cluster."
}

output "bedrock_irsa_role_arn" {
  value       = aws_iam_role.bedrock_workload.arn
  description = "IAM role ARN annotated onto the Kubernetes service account for Bedrock workloads."
}

output "bedrock_irsa_role_name" {
  value       = aws_iam_role.bedrock_workload.name
  description = "IAM role name for the Bedrock IRSA role."
}

output "bedrock_irsa_policy_arn" {
  value       = aws_iam_policy.bedrock_workload.arn
  description = "ARN of the least-privilege Bedrock IAM policy attached to the IRSA role."
}
