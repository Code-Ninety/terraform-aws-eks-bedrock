# Security Policy

## Reporting a Vulnerability

Do not open public GitHub issues for suspected security vulnerabilities.
Send vulnerability reports privately to `engineering@codeninety.com` with:

- Affected module path and release tag
- Minimal Terraform configuration or test case reproducing the finding
- Expected versus observed IAM, KMS, VPC, or Guardrail boundary behavior

We acknowledge reports within 2 business days and issue coordinated releases for confirmed vulnerabilities.

## Security Design Guarantees

- **Fail-Closed EKS Control Plane:** `endpoint_public_access` defaults to `false` and Kubernetes `secrets` use envelope encryption with a customer-managed KMS key.
- **Zero-Public-Egress VPC:** Private subnets contain no Internet Gateway or NAT Gateway routes; Bedrock, STS, CloudWatch Logs, and S3 traffic stays on AWS PrivateLink and S3 Gateway endpoints.
- **Tamper-Evident Audit Storage:** S3 Object Lock (`COMPLIANCE` or `GOVERNANCE`), versioning, public access blocks, TLS-only bucket policy, and KMS encryption are mandatory.
- **Metadata-Only Default Invocation Logging:** `text_data_delivery_enabled`, `image_data_delivery_enabled`, and `embedding_data_delivery_enabled` default to `false` so raw prompts and model completions are excluded from logs unless explicitly enabled.
- **Zero-Wildcard IRSA Permissions:** Bedrock IAM policies require explicit model, inference profile, guardrail, or knowledge base ARNs and support `aws:SourceVpce` restriction.
