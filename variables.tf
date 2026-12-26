variable "name_prefix" {
  type        = string
  description = "Lowercase alphanumeric prefix applied across KMS, VPC, S3, and Guardrail resources."

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.name_prefix)) && length(var.name_prefix) >= 3 && length(var.name_prefix) <= 24
    error_message = "name_prefix must be 3 to 24 lowercase alphanumeric or hyphen characters."
  }
}

variable "environment" {
  type        = string
  description = "Deployment environment tier (dev, staging, or prod)."

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "cluster_name" {
  type        = string
  description = "Optional explicit Amazon EKS cluster name. Defaults to <name_prefix>-<environment>-eks."
  default     = null

  validation {
    condition     = var.cluster_name == null ? true : can(regex("^[a-zA-Z][a-zA-Z0-9-]{1,98}[a-zA-Z0-9]$", var.cluster_name))
    error_message = "cluster_name must be 3 to 100 alphanumeric or hyphen characters starting with a letter."
  }
}

variable "vpc_cidr" {
  type        = string
  description = "IPv4 CIDR block allocated to the zero-egress VPC."
  default     = "10.40.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && tonumber(split("/", var.vpc_cidr)[1]) <= 20
    error_message = "vpc_cidr must be a valid IPv4 CIDR block with prefix length <= 20."
  }
}

variable "availability_zones" {
  type        = list(string)
  description = "Availability zones for multi-AZ private subnets and PrivateLink endpoints (minimum 2)."

  validation {
    condition     = length(var.availability_zones) >= 2 && length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "availability_zones must specify at least 2 distinct availability zones."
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

variable "endpoint_public_access" {
  type        = bool
  description = "Whether the EKS Kubernetes API server endpoint is reachable from the public internet. Defaults to false (fail-closed)."
  default     = false
}

variable "public_access_cidrs" {
  type        = list(string)
  description = "Allowlisted CIDR blocks when endpoint_public_access is enabled. Wildcard 0.0.0.0/0 is rejected."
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
  description = "Grant initial EKS cluster-admin access to the IAM principal provisioning the cluster. Defaults to false (fail-closed)."
  default     = false
}

variable "kms_deletion_window_in_days" {
  type        = number
  description = "Waiting period in days before KMS CMK deletion takes effect (7 to 30)."
  default     = 30

  validation {
    condition     = var.kms_deletion_window_in_days >= 7 && var.kms_deletion_window_in_days <= 30 && floor(var.kms_deletion_window_in_days) == var.kms_deletion_window_in_days
    error_message = "kms_deletion_window_in_days must be an integer between 7 and 30."
  }
}

variable "object_lock_mode" {
  type        = string
  description = "S3 Object Lock default retention mode for Bedrock audit objects (GOVERNANCE or COMPLIANCE)."
  default     = "GOVERNANCE"

  validation {
    condition     = contains(["GOVERNANCE", "COMPLIANCE"], var.object_lock_mode)
    error_message = "object_lock_mode must be GOVERNANCE or COMPLIANCE."
  }
}

variable "object_lock_retention_days" {
  type        = number
  description = "S3 Object Lock retention period in days for audit log objects (minimum 30)."
  default     = 365

  validation {
    condition     = var.object_lock_retention_days >= 30 && floor(var.object_lock_retention_days) == var.object_lock_retention_days
    error_message = "object_lock_retention_days must be an integer >= 30."
  }
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch Logs retention period in days for Bedrock, VPC Flow, and EKS logs (minimum 90)."
  default     = 365

  validation {
    condition     = var.log_retention_days >= 90 && floor(var.log_retention_days) == var.log_retention_days
    error_message = "log_retention_days must be an integer >= 90."
  }
}

variable "enable_invocation_logging" {
  type        = bool
  description = "Manage the regional Amazon Bedrock model invocation logging singleton configuration."
  default     = true
}

variable "text_data_delivery_enabled" {
  type        = bool
  description = "Include raw prompt and completion text in Bedrock invocation logs. Defaults to false to prevent PII leakage."
  default     = false
}

variable "image_data_delivery_enabled" {
  type        = bool
  description = "Include base64 image payloads in Bedrock invocation logs."
  default     = false
}

variable "embedding_data_delivery_enabled" {
  type        = bool
  description = "Include embedding vectors in Bedrock invocation logs."
  default     = false
}

variable "audit_bucket_force_destroy" {
  type        = bool
  description = "Allow Terraform destroy on non-empty S3 audit buckets when Object Lock permits. Keep false in production."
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
  description = "Explicit Amazon Bedrock foundation model or inference profile ARNs permitted for IRSA invocation."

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
  description = "Optional explicit Amazon Bedrock Knowledge Base ARNs permitted for bedrock:Retrieve."
  default     = []

  validation {
    condition = alltrue([
      for arn in var.allowed_knowledge_base_arns :
      can(regex("^arn:aws[a-z-]*:bedrock:[a-z0-9-]+:[0-9]{12}:knowledge-base/[A-Za-z0-9_-]+$", arn)) && !strcontains(arn, "*")
    ])
    error_message = "allowed_knowledge_base_arns must contain explicit Knowledge Base ARNs without wildcards."
  }
}

variable "enforce_vpce_source_condition" {
  type        = bool
  description = "Constrain Bedrock IRSA IAM statements with aws:SourceVpce matching the provisioned PrivateLink endpoints."
  default     = true
}

variable "enable_eks_node_endpoints" {
  type        = bool
  description = "Provision ec2, ecr.api, ecr.dkr, eks, and kms Interface VPC Endpoints so private EKS worker nodes can bootstrap without NAT or IGW."
  default     = true
}

variable "enable_bedrock_guardrail" {
  type        = bool
  description = "Provision a KMS-encrypted Amazon Bedrock Guardrail and bind its ARN to the IRSA policy."
  default     = true
}

variable "guardrail_name" {
  type        = string
  description = "Optional explicit Bedrock Guardrail name. Defaults to <name_prefix>-<environment>-guardrail."
  default     = null

  validation {
    condition     = var.guardrail_name == null ? true : can(regex("^[a-zA-Z0-9_-]{1,50}$", var.guardrail_name))
    error_message = "guardrail_name must be 1 to 50 alphanumeric, underscore, or hyphen characters."
  }
}

variable "guardrail_denied_topics" {
  type = list(object({
    name       = string
    definition = string
    examples   = list(string)
  }))
  description = "Optional custom denied topic definitions enforced by the Bedrock Guardrail."
  default     = []
}

variable "guardrail_custom_regex_filters" {
  type = list(object({
    name        = string
    description = string
    pattern     = string
    action      = string
  }))
  description = "Optional custom regular expression filters for proprietary identifiers."
  default     = []
}

variable "tags" {
  type        = map(string)
  description = "Additional tags applied to all provisioned resources."
  default     = {}
}
