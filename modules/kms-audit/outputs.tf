output "kms_key_arn" {
  value       = aws_kms_key.this.arn
  description = "ARN of the customer-managed KMS key."
}

output "kms_key_id" {
  value       = aws_kms_key.this.key_id
  description = "Key ID of the customer-managed KMS key."
}

output "kms_alias_arn" {
  value       = aws_kms_alias.this.arn
  description = "ARN of the KMS key alias."
}

output "audit_bucket_id" {
  value       = aws_s3_bucket.audit.id
  description = "Name of the Object Lock-enabled S3 audit bucket."
}

output "audit_bucket_arn" {
  value       = aws_s3_bucket.audit.arn
  description = "ARN of the Object Lock-enabled S3 audit bucket."
}

output "bedrock_log_group_name" {
  value       = aws_cloudwatch_log_group.bedrock.name
  description = "Name of the KMS-encrypted CloudWatch log group for Bedrock invocation logs."
}

output "bedrock_log_group_arn" {
  value       = aws_cloudwatch_log_group.bedrock.arn
  description = "ARN of the KMS-encrypted CloudWatch log group for Bedrock invocation logs."
}

output "invocation_logging_role_arn" {
  value       = try(aws_iam_role.bedrock_logging[0].arn, null)
  description = "ARN of the IAM role used by Amazon Bedrock to deliver invocation metadata to CloudWatch Logs."
}
