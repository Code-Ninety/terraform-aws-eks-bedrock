output "vpc_id" {
  value       = aws_vpc.this.id
  description = "ID of the zero-egress VPC."
}

output "vpc_cidr" {
  value       = aws_vpc.this.cidr_block
  description = "IPv4 CIDR block of the VPC."
}

output "private_subnet_ids" {
  value       = aws_subnet.private[*].id
  description = "IDs of the multi-AZ private subnets."
}

output "private_route_table_ids" {
  value       = aws_route_table.private[*].id
  description = "IDs of the private route tables (no NAT or IGW routes)."
}

output "vpce_security_group_id" {
  value       = aws_security_group.vpce.id
  description = "ID of the security group attached to Interface VPC Endpoints."
}

output "interface_endpoint_ids" {
  value       = { for k, v in aws_vpc_endpoint.interface : k => v.id }
  description = "Map of service short name to Interface VPC Endpoint ID."
}

output "bedrock_runtime_endpoint_id" {
  value       = aws_vpc_endpoint.interface["bedrock-runtime"].id
  description = "VPC Endpoint ID for com.amazonaws.<region>.bedrock-runtime."
}

output "bedrock_agent_runtime_endpoint_id" {
  value       = aws_vpc_endpoint.interface["bedrock-agent-runtime"].id
  description = "VPC Endpoint ID for com.amazonaws.<region>.bedrock-agent-runtime."
}

output "s3_gateway_endpoint_id" {
  value       = aws_vpc_endpoint.s3.id
  description = "VPC Gateway Endpoint ID for Amazon S3."
}

output "flow_log_group_arn" {
  value       = aws_cloudwatch_log_group.flow_logs.arn
  description = "ARN of the KMS-encrypted CloudWatch log group receiving VPC Flow Logs."
}
