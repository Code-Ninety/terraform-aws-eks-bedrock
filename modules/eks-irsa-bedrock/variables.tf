variable "cluster_name" {
  type        = string
  description = "Name of the private Amazon EKS cluster."

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9-]{1,98}[a-zA-Z0-9]$", var.cluster_name))
    error_message = "cluster_name must be 3 to 100 alphanumeric or hyphen characters starting with a letter."
  }
}

variable "kubernetes_version" {
  type        = string
  description = "Amazon EKS Kubernetes control plane version, for example 1.37. AWS decides which versions it accepts: https://docs.aws.amazon.com/eks/latest/userguide/kubernetes-versions.html"
  default     = "1.37"

  # Checks the format only, so a new Kubernetes release needs no change here.
  validation {
    condition     = can(regex("^1\\.[0-9]{2}$", var.kubernetes_version))
    error_message = "kubernetes_version must be a minor version such as 1.37, without a patch number."
  }
}

variable "vpc_id" {
  type        = string
  description = "VPC ID where the EKS control plane ENIs are provisioned."
}

variable "vpc_cidr" {
  type        = string
  description = "VPC IPv4 CIDR block permitted to reach the private EKS API server endpoint."

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr must be a valid IPv4 CIDR block."
  }
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnet IDs across at least 2 availability zones for the EKS cluster."

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "subnet_ids must contain at least 2 subnet IDs."
  }
}

variable "kms_key_arn" {
  type        = string
  description = "Customer-managed KMS key ARN used for EKS Kubernetes secrets envelope encryption and workload decryption."
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch Logs retention period in days for EKS control plane logs."
  default     = 365

  validation {
    condition     = var.log_retention_days >= 90 && floor(var.log_retention_days) == var.log_retention_days
    error_message = "log_retention_days must be an integer >= 90."
  }
}

variable "endpoint_public_access" {
  type        = bool
  description = "Whether the EKS Kubernetes API server endpoint is reachable from the public internet. Defaults to false (fail-closed)."
  default     = false
}

variable "public_access_cidrs" {
  type        = list(string)
  description = "Allowlisted CIDR blocks when endpoint_public_access is explicitly enabled. Wildcard 0.0.0.0/0 is rejected."
  default     = []

  validation {
    condition     = !contains(var.public_access_cidrs, "0.0.0.0/0")
    error_message = "public_access_cidrs must not contain 0.0.0.0/0."
  }
}

variable "authentication_mode" {
  type        = string
  description = "Amazon EKS cluster authentication mode (API or API_AND_CONFIG_MAP)."
  default     = "API"

  validation {
    condition     = contains(["API", "API_AND_CONFIG_MAP"], var.authentication_mode)
    error_message = "authentication_mode must be API or API_AND_CONFIG_MAP."
  }
}

variable "bootstrap_cluster_creator_admin_permissions" {
  type        = bool
  description = "Whether the IAM principal creating the cluster receives initial EKS cluster-admin access. Defaults to false (fail-closed)."
  default     = false
}

variable "workload_namespace" {
  type        = string
  description = "Kubernetes namespace bound to the Bedrock IRSA role."
  default     = "ai-workloads"

  validation {
    condition     = can(regex("^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?$", var.workload_namespace))
    error_message = "workload_namespace must be a valid Kubernetes DNS label."
  }
}

variable "workload_service_account" {
  type        = string
  description = "Kubernetes service account name bound to the Bedrock IRSA role."
  default     = "bedrock-agent"

  validation {
    condition     = can(regex("^[a-z0-9]([-a-z0-9.]{0,251}[a-z0-9])?$", var.workload_service_account))
    error_message = "workload_service_account must be a valid Kubernetes service account name."
  }
}

variable "allowed_bedrock_model_arns" {
  type        = list(string)
  description = "Explicit foundation model or inference profile ARNs permitted for bedrock:InvokeModel*."

  validation {
    condition = length(var.allowed_bedrock_model_arns) > 0 && alltrue([
      for arn in var.allowed_bedrock_model_arns :
      can(regex("^arn:aws[a-z-]*:bedrock:[a-z0-9-]+:[0-9]{0,12}:(foundation-model|inference-profile)/[A-Za-z0-9._:/-]+$", arn)) && !strcontains(arn, "*")
    ])
    error_message = "allowed_bedrock_model_arns must be a non-empty list of explicit Bedrock foundation-model or inference-profile ARNs without wildcards."
  }
}

variable "allowed_knowledge_base_arns" {
  type        = list(string)
  description = "Optional list of explicit Amazon Bedrock Knowledge Base ARNs permitted for bedrock:Retrieve."
  default     = []

  validation {
    condition = alltrue([
      for arn in var.allowed_knowledge_base_arns :
      can(regex("^arn:aws[a-z-]*:bedrock:[a-z0-9-]+:[0-9]{12}:knowledge-base/[A-Za-z0-9_-]+$", arn)) && !strcontains(arn, "*")
    ])
    error_message = "allowed_knowledge_base_arns must contain explicit Knowledge Base ARNs without wildcards."
  }
}

variable "guardrail_arn" {
  type        = string
  description = "Optional explicit Amazon Bedrock Guardrail ARN permitted for bedrock:ApplyGuardrail."
  default     = null

  validation {
    condition     = var.guardrail_arn == null ? true : length(var.guardrail_arn) > 0 && !strcontains(var.guardrail_arn, "*")
    error_message = "guardrail_arn must be non-empty and must not contain wildcards when specified."
  }
}

variable "source_vpce_ids" {
  type        = list(string)
  description = "Optional VPC Endpoint IDs enforced via aws:SourceVpce on Bedrock IAM statements."
  default     = []

  validation {
    condition = alltrue([
      for id in var.source_vpce_ids :
      length(id) > 0 && !strcontains(id, "*")
    ])
    error_message = "source_vpce_ids must not contain empty strings or wildcards."
  }
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to all resources in this module."
  default     = {}
}
