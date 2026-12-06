output "guardrail_id" {
  value       = aws_bedrock_guardrail.this.guardrail_id
  description = "ID of the Amazon Bedrock Guardrail."
}

output "guardrail_arn" {
  value       = aws_bedrock_guardrail.this.guardrail_arn
  description = "ARN of the Amazon Bedrock Guardrail."
}

output "guardrail_version" {
  value       = aws_bedrock_guardrail_version.this.version
  description = "Published immutable version number of the Bedrock Guardrail."
}

output "guardrail_created_at" {
  value       = aws_bedrock_guardrail.this.created_at
  description = "RFC3339 creation timestamp of the Bedrock Guardrail."
}
