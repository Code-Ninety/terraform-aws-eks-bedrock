# Changelog

All notable changes to this module are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-06

### Added

- `modules/kms-audit`: Customer-managed KMS key with rotation, S3 Object Lock audit bucket with TLS-only policy, KMS-encrypted CloudWatch log group, and Amazon Bedrock model invocation logging with `text_data_delivery_enabled = false` by default.
- `modules/vpc-privatelink`: Multi-AZ private-only VPC, locked-down default security group, Interface VPC Endpoints for `bedrock-runtime`, `bedrock-agent-runtime`, `sts`, and `logs`, S3 Gateway Endpoint, and KMS-encrypted VPC Flow Logs.
- `modules/eks-irsa-bedrock`: Private EKS control plane (`endpoint_public_access = false` by default), KMS envelope encryption for Kubernetes secrets, OIDC identity provider, and zero-wildcard IRSA policy with optional `aws:SourceVpce` enforcement.
- `modules/bedrock-guardrail`: KMS-encrypted Amazon Bedrock Guardrail and immutable version covering prompt attack filtering, financial/PII entity blocking or anonymization, and optional denied topics.
- Root module composition, `examples/regulated-fintech-baseline/`, offline `terraform test` mock suite, TFLint configuration, Architecture Decision Records (`ADR-001` through `ADR-003`), and GitHub Actions CI workflow.
