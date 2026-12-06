variable "name_prefix" {
  type        = string
  description = "Lowercase prefix applied to KMS aliases, S3 buckets, IAM roles, and CloudWatch log groups."

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.name_prefix)) && length(var.name_prefix) >= 3 && length(var.name_prefix) <= 32
    error_message = "name_prefix must be 3 to 32 lowercase alphanumeric or hyphen characters."
  }
}

variable "kms_deletion_window_in_days" {
  type        = number
  description = "Waiting period in days before the KMS CMK is deleted after scheduling deletion."
  default     = 30

  validation {
    condition     = var.kms_deletion_window_in_days >= 7 && var.kms_deletion_window_in_days <= 30 && floor(var.kms_deletion_window_in_days) == var.kms_deletion_window_in_days
    error_message = "kms_deletion_window_in_days must be an integer between 7 and 30."
  }
}

variable "object_lock_mode" {
  type        = string
  description = "Default S3 Object Lock retention mode for Bedrock audit objects (GOVERNANCE or COMPLIANCE)."
  default     = "GOVERNANCE"

  validation {
    condition     = contains(["GOVERNANCE", "COMPLIANCE"], var.object_lock_mode)
    error_message = "object_lock_mode must be GOVERNANCE or COMPLIANCE."
  }
}

variable "object_lock_retention_days" {
  type        = number
  description = "Default S3 Object Lock retention period in days for audit log objects."
  default     = 365

  validation {
    condition     = var.object_lock_retention_days >= 30 && floor(var.object_lock_retention_days) == var.object_lock_retention_days
    error_message = "object_lock_retention_days must be an integer >= 30."
  }
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch Logs retention period in days for Bedrock invocation logs."
  default     = 365

  validation {
    condition     = var.log_retention_days >= 90 && floor(var.log_retention_days) == var.log_retention_days
    error_message = "log_retention_days must be an integer >= 90."
  }
}

variable "s3_log_key_prefix" {
  type        = string
  description = "S3 key prefix under which Amazon Bedrock writes invocation audit logs."
  default     = "bedrock-invocations"

  validation {
    condition     = length(var.s3_log_key_prefix) > 0 && !startswith(var.s3_log_key_prefix, "/") && !endswith(var.s3_log_key_prefix, "/")
    error_message = "s3_log_key_prefix must be non-empty without leading or trailing slashes."
  }
}

variable "enable_invocation_logging" {
  type        = bool
  description = "Whether to manage the regional Amazon Bedrock model invocation logging singleton configuration."
  default     = true
}

variable "text_data_delivery_enabled" {
  type        = bool
  description = "Whether Bedrock invocation logs include raw prompt and completion text. Defaults to false to prevent PII/cardholder data leakage."
  default     = false
}

variable "image_data_delivery_enabled" {
  type        = bool
  description = "Whether Bedrock invocation logs include base64 image payloads."
  default     = false
}

variable "embedding_data_delivery_enabled" {
  type        = bool
  description = "Whether Bedrock invocation logs include embedding vectors."
  default     = false
}

variable "audit_bucket_force_destroy" {
  type        = bool
  description = "Allow Terraform destroy on non-empty S3 buckets when Object Lock permits. Keep false in production."
  default     = false
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to all resources in this module."
  default     = {}
}
