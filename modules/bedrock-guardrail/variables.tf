variable "guardrail_name" {
  type        = string
  description = "Name of the Amazon Bedrock Guardrail."

  validation {
    condition     = can(regex("^[a-zA-Z0-9_-]{1,50}$", var.guardrail_name))
    error_message = "guardrail_name must be 1 to 50 alphanumeric, underscore, or hyphen characters."
  }
}

variable "description" {
  type        = string
  description = "Human-readable purpose of the Amazon Bedrock Guardrail."
  default     = "Enterprise Bedrock Guardrail for prompt attack defense and PII/PCI filtering"
}

variable "kms_key_arn" {
  type        = string
  description = "Customer-managed KMS key ARN used to encrypt the Bedrock Guardrail."
}

variable "blocked_input_messaging" {
  type        = string
  description = "Response returned when a user prompt violates input guardrail policies."
  default     = "This request was blocked by security and compliance policy."
}

variable "blocked_outputs_messaging" {
  type        = string
  description = "Response returned when a foundation model completion violates output guardrail policies."
  default     = "This response was blocked by security and compliance policy."
}

variable "content_filters" {
  type = list(object({
    type            = string
    input_strength  = string
    output_strength = string
  }))
  description = "Content moderation and prompt-attack filter definitions."
  default = [
    {
      type            = "PROMPT_ATTACK"
      input_strength  = "HIGH"
      output_strength = "NONE"
    },
    {
      type            = "HATE"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    },
    {
      type            = "INSULTS"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    },
    {
      type            = "SEXUAL"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    },
    {
      type            = "VIOLENCE"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    },
    {
      type            = "MISCONDUCT"
      input_strength  = "HIGH"
      output_strength = "HIGH"
    }
  ]

  validation {
    condition = length(var.content_filters) > 0 && alltrue([
      for f in var.content_filters :
      contains(["PROMPT_ATTACK", "HATE", "INSULTS", "SEXUAL", "VIOLENCE", "MISCONDUCT"], f.type) &&
      contains(["NONE", "LOW", "MEDIUM", "HIGH"], f.input_strength) &&
      contains(["NONE", "LOW", "MEDIUM", "HIGH"], f.output_strength)
    ])
    error_message = "content_filters must contain valid Bedrock filter types and strength values (NONE, LOW, MEDIUM, HIGH)."
  }
}

variable "pii_entities" {
  type = list(object({
    type   = string
    action = string
  }))
  description = "PII and credential entity filters configured as BLOCK or ANONYMIZE."
  default = [
    {
      type   = "CREDIT_DEBIT_CARD_NUMBER"
      action = "BLOCK"
    },
    {
      type   = "US_SOCIAL_SECURITY_NUMBER"
      action = "BLOCK"
    },
    {
      type   = "INTERNATIONAL_BANK_ACCOUNT_NUMBER"
      action = "BLOCK"
    },
    {
      type   = "AWS_ACCESS_KEY"
      action = "BLOCK"
    },
    {
      type   = "AWS_SECRET_KEY"
      action = "BLOCK"
    },
    {
      type   = "EMAIL"
      action = "ANONYMIZE"
    },
    {
      type   = "PHONE"
      action = "ANONYMIZE"
    }
  ]

  validation {
    condition = length(var.pii_entities) > 0 && alltrue([
      for p in var.pii_entities :
      contains(["BLOCK", "ANONYMIZE"], p.action)
    ])
    error_message = "pii_entities must be non-empty and each action must be BLOCK or ANONYMIZE."
  }
}

variable "custom_regex_filters" {
  type = list(object({
    name        = string
    description = string
    pattern     = string
    action      = string
  }))
  description = "Optional custom regular expression filters for proprietary identifiers."
  default     = []

  validation {
    condition = alltrue([
      for r in var.custom_regex_filters :
      contains(["BLOCK", "ANONYMIZE"], r.action)
    ])
    error_message = "custom_regex_filters action must be BLOCK or ANONYMIZE."
  }
}

variable "denied_topics" {
  type = list(object({
    name       = string
    definition = string
    examples   = list(string)
  }))
  description = "Optional custom denied topic definitions enforced by the guardrail."
  default     = []
}

variable "version_description" {
  type        = string
  description = "Description attached to the published immutable guardrail version."
  default     = "Immutable guardrail version managed by Terraform"
}

variable "skip_destroy_version" {
  type        = bool
  description = "Retain published guardrail version when Terraform destroys the version resource."
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to the Bedrock Guardrail."
  default     = {}
}
