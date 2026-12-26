variable "aws_region" {
  type        = string
  description = "Target AWS region supporting Amazon Bedrock PrivateLink and Guardrails."
  default     = "us-east-1"
}

provider "aws" {
  region = var.aws_region
}

module "eks_bedrock" {
  source = "../.."

  name_prefix        = "finpay"
  environment        = "prod"
  vpc_cidr           = "10.40.0.0/16"
  availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]
  kubernetes_version = "1.37"

  endpoint_public_access     = false
  object_lock_mode           = "COMPLIANCE"
  object_lock_retention_days = 2555
  log_retention_days         = 365
  text_data_delivery_enabled = false

  workload_namespace       = "payments-ai"
  workload_service_account = "kyc-reviewer"

  # The profile, and the model in each region the profile uses when called from us-east-1.
  allowed_bedrock_model_arns = [
    "arn:aws:bedrock:us-east-1:123456789012:inference-profile/us.anthropic.claude-sonnet-5-6",
    "arn:aws:bedrock:us-east-1::foundation-model/anthropic.claude-sonnet-5-6",
    "arn:aws:bedrock:us-east-2::foundation-model/anthropic.claude-sonnet-5-6",
    "arn:aws:bedrock:us-west-2::foundation-model/anthropic.claude-sonnet-5-6",
    "arn:aws:bedrock:us-east-1::foundation-model/amazon.titan-embed-text-v2:0"
  ]

  guardrail_custom_regex_filters = [
    {
      name        = "internal-ledger-id"
      description = "Block internal core-banking ledger identifiers"
      pattern     = "LDG-[0-9]{8}"
      action      = "BLOCK"
    }
  ]

  guardrail_denied_topics = [
    {
      name       = "unauthorized-investment-advice"
      definition = "Requests asking the assistant to recommend securities, buy/sell timing, or guaranteed portfolio returns."
      examples = [
        "Which stock should I buy before earnings tomorrow?",
        "Recommend a guaranteed high-yield bond allocation for my savings."
      ]
    }
  ]

  tags = {
    CostCenter = "regulated-ai-platform"
    Compliance = "iso27001-soc2-pci"
  }
}
