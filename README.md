# terraform-aws-eks-bedrock

Opinionated Terraform baseline (`>= 1.8.0`, `hashicorp/aws >= 5.70, < 6.0`) for running Amazon Bedrock workloads from Amazon EKS without public internet egress, wildcard IAM permissions, or unencrypted prompt telemetry.

Designed for ISO 27001, SOC 2, and PCI DSS v4.0 regulated environments where security teams require deterministic, testable guardrails in infrastructure code.

## Architecture

```mermaid
flowchart LR
  Pod["EKS Workload Pod (IRSA ServiceAccount)"] -->|STS AssumeRoleWithWebIdentity| STS["STS Interface Endpoint"]
  Pod -->|HTTPS 443 PrivateLink| BR["Bedrock Runtime Endpoint"]
  Pod -->|HTTPS 443 PrivateLink| BAR["Bedrock Agent Runtime Endpoint"]
  BR --> Guard["Bedrock Guardrail (KMS Encrypted)"]
  BR --> FM["Explicit Foundation Models"]
  BR --> Logs["Invocation Metadata Logs (Text Off by Default)"]
  Logs --> CW["CloudWatch Logs (KMS, >= 90d)"]
  Logs --> S3["S3 Audit Bucket (Object Lock + TLS Only)"]
```

## Module Layout

| Path | Responsibility | Key Controls |
| --- | --- | --- |
| `modules/kms-audit/` | Encryption and audit storage | Auto-rotating KMS CMK with scoped EKS grants, S3 Object Lock (`GOVERNANCE` or `COMPLIANCE`), 90-day `GLACIER_IR` lifecycle transition, public access block, TLS-only policy, metadata-only Bedrock logging (`text_data_delivery_enabled = false`) |
| `modules/vpc-privatelink/` | Zero-egress network boundary | Multi-AZ private subnets with no IGW or NAT Gateway, locked-down default SG, 9 default Interface endpoints (`bedrock-runtime`, `bedrock-agent-runtime`, `sts`, `logs`, `ec2`, `ecr.api`, `ecr.dkr`, `eks`, `kms`), anti-exfiltration S3 Gateway endpoint (`aws:ResourceAccount`), KMS VPC Flow Logs |
| `modules/eks-irsa-bedrock/` | Compute control plane and identity | Private EKS endpoint (`endpoint_public_access = false`), `API` auth mode (`bootstrap_cluster_creator_admin_permissions = false`), KMS secrets envelope encryption with cluster KMS IAM policy, 5 control plane log types, OIDC provider, explicit-ARN IRSA policy with `aws:SourceVpce` and `kms:ViaService` |
| `modules/bedrock-guardrail/` | Runtime prompt and PII policy | KMS-encrypted Guardrail and auto-replaced immutable version (`create_before_destroy` + `replace_triggered_by`) blocking prompt attacks, card numbers, SSNs, IBANs, and AWS keys; anonymizing emails and phone numbers |

## Quickstart

```hcl
module "eks_bedrock" {
  source = "git::https://github.com/Code-Ninety/terraform-aws-eks-bedrock.git?ref=v1.1.1"

  name_prefix        = "finpay"
  environment        = "prod"
  availability_zones = ["us-east-1a", "us-east-1b"]

  object_lock_mode           = "COMPLIANCE"
  object_lock_retention_days = 365
  log_retention_days         = 365

  allowed_bedrock_model_arns = [
    "arn:aws:bedrock:us-east-1::foundation-model/anthropic.claude-3-5-sonnet-20241022-v2:0"
  ]
}
```

See [examples/regulated-fintech-baseline](examples/regulated-fintech-baseline/) for a complete configuration with custom denied topics and core-banking regex filters.

## Compliance Control Mapping

| Control | Framework Mapping | Enforcement in This Module |
| --- | --- | --- |
| Private API & zero-egress AI routing | ISO 27001 A.8.20 / A.8.22, PCI DSS 1.3 | `aws_eks_cluster.vpc_config` (`endpoint_public_access = false`), zero NAT/IGW routes, PrivateLink endpoints for Bedrock, STS, and Logs |
| Key management & envelope encryption | ISO 27001 A.8.24, SOC 2 CC6.1, PCI DSS 3.5 | Customer-managed `aws_kms_key` with `enable_key_rotation = true`, EKS `secrets` encryption, KMS-encrypted Guardrails and log groups |
| Tamper-evident audit retention | ISO 27001 A.8.15, SOC 2 CC7.2, PCI DSS 10.5 | S3 Object Lock (`>= 30` days), versioning, `aws:SecureTransport` deny policy, CloudWatch log retention (`>= 90` days), VPC Flow Logs (`ALL`) |
| PII & credential minimization | PCI DSS 3.3, GDPR Art. 5(1)(c) | `text_data_delivery_enabled = false` default on invocation logs; Guardrail `BLOCK` on PAN, SSN, IBAN, and AWS credentials. The module's IAM policy lets the role apply the guardrail but does not force it. To force it, add a `Deny` statement with the [`bedrock:GuardrailIdentifier`](https://docs.aws.amazon.com/bedrock/latest/userguide/guardrails-permissions-id.html) condition key to the role; read the limits on that AWS page first |
| Least-privilege workload identity | ISO 27001 A.8.2, SOC 2 CC6.3, PCI DSS 7.2 | OIDC IRSA bound to single `namespace:service_account`; variable validations reject wildcard `*` model ARNs; `aws:SourceVpce` and `kms:ViaService` conditions |

## AWS EKS Blueprints & Control Tower vs. Regulated AI Bedrock Baseline

Teams already operating AWS Control Tower and `terraform-aws-modules/eks` or AWS EKS Blueprints often ask whether they should adopt those upstream frameworks or this module.

- **Use AWS Control Tower + AWS EKS Blueprints** when you need organization-wide account vending, SCP guardrails, Karpenter/Cilium add-on orchestration, GitOps ArgoCD bootstrapping, or managed worker node groups across dozens of general-purpose application clusters. This repository intentionally does not provision managed node groups, Karpenter, or Kubernetes Helm add-ons so teams can pair the cluster with their preferred compute and GitOps stack.
- **Use `terraform-aws-eks-bedrock`** when your immediate compliance bottleneck is proving to security auditors that generative AI workloads on EKS cannot leak prompts over the public internet, cannot call unapproved foundation models, and emit immutable metadata logs without duplicating raw customer PII.

You can also compose the child modules independently: adopt `modules/kms-audit/` and `modules/bedrock-guardrail/` alongside an existing EKS Blueprints cluster while keeping your existing node-pool tooling intact.

## Core Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `name_prefix` | `string` | required | Prefix for KMS, VPC, S3, and Guardrail resources (3-24 chars) |
| `environment` | `string` | required | Target tier: `dev`, `staging`, or `prod` |
| `availability_zones` | `list(string)` | required | At least 2 distinct AZs for private subnets and PrivateLink |
| `allowed_bedrock_model_arns` | `list(string)` | required | Non-empty explicit foundation model or inference profile ARNs (no `*`) |
| `endpoint_public_access` | `bool` | `false` | Public EKS API server access toggle (fail-closed) |
| `authentication_mode` | `string` | `"API"` | EKS cluster authentication mode (`API` or `API_AND_CONFIG_MAP`) |
| `bootstrap_cluster_creator_admin_permissions` | `bool` | `false` | Grant initial EKS cluster-admin access to cluster creator (fail-closed) |
| `enable_eks_node_endpoints` | `bool` | `true` | Provision `ec2`, `ecr.api`, `ecr.dkr`, `eks`, and `kms` Interface VPC Endpoints |
| `object_lock_mode` | `string` | `"GOVERNANCE"` | S3 Object Lock retention mode (`GOVERNANCE` or `COMPLIANCE`) |
| `object_lock_retention_days` | `number` | `365` | Object Lock retention days (`>= 30`) |
| `log_retention_days` | `number` | `365` | CloudWatch Logs retention days (`>= 90`) |
| `text_data_delivery_enabled` | `bool` | `false` | Deliver raw prompts and completions to invocation logs |
| `enforce_vpce_source_condition` | `bool` | `true` | Enforce `aws:SourceVpce` on Bedrock IRSA statements |

## Core Outputs

| Name | Description |
| --- | --- |
| `kms_key_arn` | Customer-managed KMS key ARN |
| `audit_bucket_id` | Object Lock S3 audit bucket name |
| `bedrock_log_group_name` | KMS-encrypted CloudWatch log group for invocation metadata |
| `vpc_id` | Zero-egress VPC ID |
| `bedrock_runtime_endpoint_id` | PrivateLink Interface Endpoint ID for `bedrock-runtime` |
| `cluster_endpoint` | Private EKS API server endpoint |
| `cluster_security_group_id` | EKS-managed cluster security group ID |
| `interface_endpoint_ids` | Map of AWS service short names to Interface VPC Endpoint IDs |
| `bedrock_irsa_role_arn` | Least-privilege IRSA role ARN for the Kubernetes ServiceAccount |
| `guardrail_id` | Bedrock Guardrail ID |
| `guardrail_version` | Published immutable Guardrail version |

## Architecture Decision Records

- [ADR-001: Zero-Egress Interface VPC Endpoints Over NAT Gateway Routing](docs/adr/ADR-001.md)
- [ADR-002: Metadata-Only Default Invocation Logging With S3 Object Lock](docs/adr/ADR-002.md)
- [ADR-003: Explicit-ARN IRSA Policies With Optional SourceVpce Enforcement](docs/adr/ADR-003.md)

## Local Verification

```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
tflint --init && tflint --recursive
terraform test -verbose
```

## License and Enterprise Support

Licensed under the [MIT License](LICENSE), Copyright (c) 2026 Code Ninety (Private) Limited.

Maintained by [Code Ninety AWS Engineering](https://codeninety.com/services/aws-partner-pakistan). For security reports, see [SECURITY.md](SECURITY.md).
