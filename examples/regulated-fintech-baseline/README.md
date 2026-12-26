# Regulated Fintech Baseline Example

This example configures the root module for a production payments and KYC workload:

- Three-AZ zero-egress VPC (`us-east-1a`, `us-east-1b`, `us-east-1c`) with Bedrock PrivateLink and S3 Gateway endpoints
- Private-only EKS control plane (`endpoint_public_access = false`)
- S3 Object Lock in `COMPLIANCE` mode with 2555-day (7-year) retention and metadata-only invocation logging (`text_data_delivery_enabled = false`)
- Bedrock Guardrail blocking financial/credential PII, prompt attacks, custom ledger IDs, and unauthorized investment advice
- IRSA role scoped to `payments-ai/kyc-reviewer` with an explicit Claude Sonnet 5.6 US inference profile ARN, underlying regional foundation model ARNs, and Titan Embed v2 ARN

## Usage

```bash
terraform init
terraform plan -out=tfplan
```

Run `terraform apply tfplan` from inside the target VPC or over a private AWS Direct Connect / VPN link to reach the private EKS API endpoint afterward.
