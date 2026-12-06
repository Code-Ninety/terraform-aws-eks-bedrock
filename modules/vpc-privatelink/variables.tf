variable "name_prefix" {
  type        = string
  description = "Lowercase prefix applied to VPC, subnet, security group, endpoint, and flow log resources."

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.name_prefix)) && length(var.name_prefix) >= 3 && length(var.name_prefix) <= 32
    error_message = "name_prefix must be 3 to 32 lowercase alphanumeric or hyphen characters."
  }
}

variable "cluster_name" {
  type        = string
  description = "EKS cluster name used to tag private subnets for internal load balancer discovery."

  validation {
    condition     = length(var.cluster_name) >= 3 && length(var.cluster_name) <= 100
    error_message = "cluster_name must be between 3 and 100 characters."
  }
}

variable "vpc_cidr" {
  type        = string
  description = "IPv4 CIDR block for the zero-egress VPC (must provide /20 or larger for multi-AZ EKS pods)."
  default     = "10.40.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && tonumber(split("/", var.vpc_cidr)[1]) <= 20
    error_message = "vpc_cidr must be a valid IPv4 CIDR with prefix length <= 20."
  }
}

variable "availability_zones" {
  type        = list(string)
  description = "List of AWS availability zones for private subnets (minimum 2 for EKS control plane and HA PrivateLink)."

  validation {
    condition     = length(var.availability_zones) >= 2 && length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "availability_zones must contain at least 2 distinct availability zones."
  }
}

variable "kms_key_arn" {
  type        = string
  description = "ARN of the customer-managed KMS key encrypting VPC Flow Logs."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:key/", var.kms_key_arn))
    error_message = "kms_key_arn must be a valid AWS KMS key ARN."
  }
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch Logs retention period in days for VPC Flow Logs."
  default     = 365

  validation {
    condition     = var.log_retention_days >= 90 && floor(var.log_retention_days) == var.log_retention_days
    error_message = "log_retention_days must be an integer >= 90."
  }
}

variable "enable_eks_node_endpoints" {
  type        = bool
  description = "Provision ec2, ecr.api, ecr.dkr, eks, and kms Interface VPC Endpoints so private EKS worker nodes can bootstrap and pull images without NAT or IGW."
  default     = true
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to all resources in this module."
  default     = {}
}
