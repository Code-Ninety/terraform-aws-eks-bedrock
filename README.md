# AWS EKS Terraform module for Amazon Bedrock

[![Tests](https://github.com/Code-Ninety/terraform-aws-eks-bedrock/actions/workflows/ci.yml/badge.svg)](https://github.com/Code-Ninety/terraform-aws-eks-bedrock/actions/workflows/ci.yml) [![Security](https://github.com/Code-Ninety/terraform-aws-eks-bedrock/actions/workflows/security.yml/badge.svg)](https://github.com/Code-Ninety/terraform-aws-eks-bedrock/actions/workflows/security.yml)

This AWS EKS Terraform module creates a private Kubernetes cluster whose pods call Amazon Bedrock over AWS PrivateLink. The VPC has no internet gateway and no NAT gateway.

It is for teams that run their applications on Amazon EKS, want to use Bedrock models from there, and may not send that traffic over the public internet.

Try it without an AWS account. The 17 tests run against a stand-in for AWS and create nothing:

```bash
git clone https://github.com/Code-Ninety/terraform-aws-eks-bedrock.git && cd terraform-aws-eks-bedrock && terraform init -backend=false && terraform test
```

To create the cluster you need an AWS account, access to the Bedrock models you list, Terraform 1.8 or newer and the AWS provider from 5.70 up to, but not including, 6.0. AWS charges for the cluster, the VPC endpoints, the KMS key and the logs.

## What it does not do

- It does not create worker nodes, Karpenter or Kubernetes add-ons. Bring your own.
- It does not give anyone admin access to the cluster. Add an [EKS access entry](https://docs.aws.amazon.com/eks/latest/userguide/access-entries.html), or set `bootstrap_cluster_creator_admin_permissions = true` before the first apply.
- It does not connect the VPC to your network. The Kubernetes API is private, so `kubectl` only works from inside the VPC or over a VPN, peering or Direct Connect that you add.
- It does not support `global.` inference profiles.
- It does not force the guardrail on every call. The role may use it; your application has to send it.
- It does not make you compliant with a standard by itself.

For a general EKS cluster without the Bedrock parts, use [terraform-aws-modules/eks](https://registry.terraform.io/modules/terraform-aws-modules/eks/aws).

## Create the cluster

```hcl
provider "aws" {
  region = "us-east-1"
}

module "eks_bedrock" {
  source  = "Code-Ninety/eks-bedrock/aws"
  version = "1.2.0"

  name_prefix        = "example"
  environment        = "dev"
  availability_zones = ["us-east-1a", "us-east-1b"]
  kubernetes_version = "1.37"

  allowed_bedrock_model_arns = [
    "arn:aws:bedrock:us-east-1::foundation-model/MODEL_ID"
  ]
}
```

Three things to know before you apply it:

- **Set `kubernetes_version` yourself.** The default, 1.37, is in standard support until 1 December 2027. [AWS decides which versions it accepts](https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html) and charges more for those in extended support. For a cluster you already have, set the version it runs now and go up one minor version at a time, because AWS refuses larger steps.
- **Models with an inference profile.** Most current Claude models are only offered through one. List the ARN of the profile and the ARN of the model in each region the profile uses, as [AWS describes](https://docs.aws.amazon.com/bedrock/latest/userguide/inference-profiles-prereq.html).
- **Bedrock logging is one setting per account and region.** The module takes it over. If you already log Bedrock calls there, set `enable_invocation_logging = false`.

A longer configuration with three zones, blocked topics and a pattern filter is in [examples/regulated-fintech-baseline](examples/regulated-fintech-baseline/). It uses Kubernetes 1.37 and Claude Sonnet 5.6. Put your own AWS account number into the ARN of the inference profile.

## Call Bedrock from a pod

The module makes an IAM role for one Kubernetes service account, `bedrock-agent` in the namespace `ai-workloads` unless you change it. Put the role on the service account:

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: bedrock-agent
  namespace: ai-workloads
  annotations:
    eks.amazonaws.com/role-arn: ROLE_ARN # output bedrock_irsa_role_arn
```

Pods with this service account can call the models you listed and no others, and only through the VPC endpoints.

## What it creates

| Part | Contents |
| --- | --- |
| `modules/vpc-privatelink` | VPC with private subnets, nine interface endpoints (`bedrock-runtime`, `bedrock-agent-runtime`, `sts`, `logs`, `ec2`, `ecr.api`, `ecr.dkr`, `eks`, `kms`), an S3 gateway endpoint limited to your account and the ECR image layers, VPC flow logs |
| `modules/eks-irsa-bedrock` | EKS cluster with a private API, encrypted secrets and all five control plane logs, the OIDC provider, the IAM role for your pods |
| `modules/bedrock-guardrail` | A guardrail that blocks prompt attacks, card numbers, US social security numbers, IBANs and AWS keys, masks email addresses and phone numbers, and filters harmful content |
| `modules/kms-audit` | KMS key with yearly rotation, S3 bucket with Object Lock, Bedrock call logs in CloudWatch and S3 |

The Terraform AWS Bedrock resources among these are the guardrail, its version and the logging setting.

The logs hold the details of each Bedrock call but not the text of prompts and answers, unless you set `text_data_delivery_enabled = true`. While Object Lock holds the logs, `terraform destroy` cannot empty the bucket. In `COMPLIANCE` mode nobody can shorten that time.

## Use only the guardrail

The guardrail also works alone, as a small AWS Bedrock Terraform module for a cluster you already have:

```hcl
module "guardrail" {
  source  = "Code-Ninety/eks-bedrock/aws//modules/bedrock-guardrail"
  version = "1.2.0"

  guardrail_name = "example-guardrail"
  kms_key_arn    = "YOUR_KMS_KEY_ARN"
}
```

To make the guardrail compulsory, add a `Deny` statement with the [`bedrock:GuardrailIdentifier`](https://docs.aws.amazon.com/bedrock/latest/userguide/guardrails-permissions-id.html) condition key to the role. Read the limits on that AWS page first.

## Inputs

| Name | Default | Meaning |
| --- | --- | --- |
| `name_prefix` | required | Start of the resource names, 3 to 24 characters |
| `environment` | required | `dev`, `staging` or `prod` |
| `availability_zones` | required | At least two zones |
| `allowed_bedrock_model_arns` | required | Models the pods may call, without `*` |
| `allowed_knowledge_base_arns` | `[]` | Bedrock Knowledge Bases the pods may search |
| `kubernetes_version` | `"1.37"` | Kubernetes minor version, see above |
| `vpc_cidr` | `"10.40.0.0/16"` | Address range of the VPC |
| `workload_namespace` | `"ai-workloads"` | Namespace of the service account |
| `workload_service_account` | `"bedrock-agent"` | Service account that may call Bedrock |
| `endpoint_public_access` | `false` | Opens the Kubernetes API to the addresses in `public_access_cidrs` |
| `authentication_mode` | `"API"` | `API` or `API_AND_CONFIG_MAP` |
| `bootstrap_cluster_creator_admin_permissions` | `false` | Makes whoever creates the cluster its admin |
| `enable_eks_node_endpoints` | `true` | Endpoints that worker nodes need without internet |
| `enable_bedrock_guardrail` | `true` | Creates the guardrail |
| `enable_invocation_logging` | `true` | Manages Bedrock logging for the region |
| `text_data_delivery_enabled` | `false` | Logs the text of prompts and answers |
| `object_lock_mode` | `"GOVERNANCE"` | `GOVERNANCE` or `COMPLIANCE` |
| `object_lock_retention_days` | `365` | At least 30 |
| `log_retention_days` | `365` | At least 90 |
| `enforce_vpce_source_condition` | `true` | Role works only through the VPC endpoints |

All inputs are in [variables.tf](variables.tf).

## Outputs

| Name | Meaning |
| --- | --- |
| `cluster_name`, `cluster_endpoint` | Name and private address of the cluster |
| `cluster_security_group_id` | Security group for your worker nodes |
| `vpc_id`, `private_subnet_ids` | Network for your worker nodes |
| `bedrock_irsa_role_arn` | Role for the service account |
| `guardrail_id`, `guardrail_version` | Guardrail to send with each call |
| `audit_bucket_id`, `bedrock_log_group_name` | Where the logs are |
| `kms_key_arn` | Key that encrypts all of it |

All outputs are in [outputs.tf](outputs.tf).

## Which controls it can help with

If you have to meet ISO 27001, SOC 2 or PCI DSS, these parts are what an auditor may ask about:

| Part | Related controls |
| --- | --- |
| Private Kubernetes API, no internet route, VPC endpoints | ISO 27001 A.8.20 and A.8.22, PCI DSS 1.3 |
| Own KMS key with rotation, encrypted secrets, guardrail and logs | ISO 27001 A.8.24, SOC 2 CC6.1, PCI DSS 3.5 |
| Object Lock, flow logs, minimum log retention | ISO 27001 A.8.15, SOC 2 CC7.2, PCI DSS 10.5 |
| Prompt text not logged, card numbers blocked by the guardrail | GDPR Art. 5(1)(c) |
| Role for one service account, no wildcard model ARNs | ISO 27001 A.8.2, SOC 2 CC6.3, PCI DSS 7.2 |

## Check a change

```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
tflint --init && tflint --recursive
terraform test -verbose
```

Machines run the same on every change, together with a search for secrets in the whole history and a check of the workflows themselves. [Anyone can read the runs](https://github.com/Code-Ninety/terraform-aws-eks-bedrock/actions).

## Help and changes

[Issues](https://github.com/Code-Ninety/terraform-aws-eks-bedrock/issues) | [Changelog](CHANGELOG.md) | [Contributing](CONTRIBUTING.md) | [Security](SECURITY.md) | [MIT license](LICENSE)

Maintained by [Code Ninety, AWS consulting](https://codeninety.com/services/aws-partner-pakistan)
