# Changelog

All notable changes to this module are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.2.0] - 2026-12-27

### Before you update
- The default `kubernetes_version` goes from 1.31 to 1.37. If your configuration does not set it, set it to the version your cluster runs now before you apply. AWS updates a cluster one minor version at a time and refuses the larger step. Support for 1.31 ended in November 2026 and AWS updates such clusters by itself, so look up the version first.

### Changed
- `kubernetes_version` defaults to 1.37, which AWS keeps in standard support until 1 December 2027.
- The check on `kubernetes_version` looks at the format only (`1.37`), so new Kubernetes versions work without an update of this module. AWS decides which versions it accepts.
- `examples/regulated-fintech-baseline` uses Kubernetes 1.37 and Claude Sonnet 5.6 with its US inference profile. It named Kubernetes 1.31 and Claude Sonnet 4, which AWS no longer offers.

### Added
- Tests for the default version, the format check and the example.

## [1.1.2] - 2026-12-27

Documentation only, no Terraform code changes.

- Rewrote the README in plain words, with a list of what the module does not do.
- The README examples set `kubernetes_version = "1.33"`, because AWS no longer creates clusters with the default, 1.31.
- Removed the reference to PCI DSS 3.3 from the table of controls. It covers sensitive authentication data, not card numbers in prompts.
- The release texts carry keywords and a line that says who maintains the project.

## [1.1.1] - 2026-12-27

### Fixed
- `README.md`: 1.1.0 said that AWS IAM cannot force a guardrail on `bedrock:InvokeModel`. It can, with the `bedrock:GuardrailIdentifier` condition key. The compliance table now says so and links to the AWS page. No Terraform code changed.

### Added
- A release now also goes to Zenodo and Codeberg (`release/`, `.github/workflows/publish.yml`).

## [1.1.0] - 2026-12-06

### Added

- `modules/eks-irsa-bedrock`: Added `aws_iam_role_policy.cluster_kms` granting `kms:Encrypt`, `kms:Decrypt`, `kms:ListGrants`, `kms:DescribeKey`, and `kms:CreateGrant` (conditioned on `kms:GrantIsForAWSResource = "true"`) so EKS Kubernetes secrets envelope encryption applies cleanly on live AWS accounts.
- `modules/eks-irsa-bedrock` & root module: Added configurable `authentication_mode` (default `"API"`) and exported `cluster_security_group_id`.
- `modules/vpc-privatelink` & root module: Added `enable_eks_node_endpoints` (default `true`) to provision `ec2`, `ecr.api`, `ecr.dkr`, `eks`, and `kms` Interface VPC Endpoints alongside `bedrock-runtime`, `bedrock-agent-runtime`, `sts`, and `logs` (9 Interface endpoints total) for NAT-free worker node bootstrap.
- `modules/kms-audit`: Added `aws_s3_bucket_lifecycle_configuration.audit` transitioning audit logs to `GLACIER_IR` after 90 days.
- `.tflint.hcl`: Enabled `tflint-ruleset-aws` (`0.34.0`) for AWS provider static checks.

### Changed

- `modules/eks-irsa-bedrock` & root module: Changed `bootstrap_cluster_creator_admin_permissions` default to `false` (fail-closed) and `authentication_mode` default to `"API"`.
- `modules/eks-irsa-bedrock`: Scoped pod IRSA KMS permissions with `kms:ViaService = "bedrock.<region>.amazonaws.com"` so workloads cannot decrypt S3 audit logs or EKS secrets directly.
- `modules/vpc-privatelink`: Replaced the S3 Gateway Endpoint policy with an anti-exfiltration policy enforcing `aws:PrincipalAccount` and `aws:ResourceAccount` (with read-only allowance for the regional AWS ECR `prod-<region>-starport-layer-bucket`), and removed the redundant `aws_vpc_security_group_egress_rule.vpce_https_vpc` rule from the stateful VPC endpoint security group.
- `examples/regulated-fintech-baseline`: Updated `allowed_bedrock_model_arns` to demonstrate both a Claude Sonnet 4 cross-region inference profile ARN and its underlying regional foundation model ARNs.
- `README.md`: Clarified in the compliance mapping that AWS IAM cannot force `guardrailIdentifier` on `bedrock:InvokeModel`, so mandatory guardrail enforcement pairs with an application-layer gateway such as `Code-Ninety/claude-bedrock-mcp-server`.

### Fixed

- `modules/bedrock-guardrail`: Added `lifecycle { create_before_destroy = true; replace_triggered_by = [aws_bedrock_guardrail.this] }` to `aws_bedrock_guardrail_version.this` so guardrail rule changes publish a new immutable version instead of remaining pinned to `"1"`.
- `modules/kms-audit`: Separated KMS key policy statements for `eks.amazonaws.com` `DescribeKey`/`CreateGrant` and added `aws_s3_bucket_server_side_encryption_configuration.audit` and `aws_s3_bucket_policy.audit` to `depends_on` on `aws_bedrock_model_invocation_logging_configuration.this`.

## [1.0.0] - 2026-12-06

### Added

- `modules/kms-audit`: Customer-managed KMS key with rotation, S3 Object Lock audit bucket with TLS-only policy, KMS-encrypted CloudWatch log group, and Amazon Bedrock model invocation logging with `text_data_delivery_enabled = false` by default.
- `modules/vpc-privatelink`: Multi-AZ private-only VPC, locked-down default security group, Interface VPC Endpoints for `bedrock-runtime`, `bedrock-agent-runtime`, `sts`, and `logs`, S3 Gateway Endpoint, and KMS-encrypted VPC Flow Logs.
- `modules/eks-irsa-bedrock`: Private EKS control plane (`endpoint_public_access = false` by default), KMS envelope encryption for Kubernetes secrets, OIDC identity provider, and zero-wildcard IRSA policy with optional `aws:SourceVpce` enforcement.
- `modules/bedrock-guardrail`: KMS-encrypted Amazon Bedrock Guardrail and immutable version covering prompt attack filtering, financial/PII entity blocking or anonymization, and optional denied topics.
- Root module composition, `examples/regulated-fintech-baseline/`, offline `terraform test` mock suite, TFLint configuration, Architecture Decision Records (`ADR-001` through `ADR-003`), and GitHub Actions CI workflow.
