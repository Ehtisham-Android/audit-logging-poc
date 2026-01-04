variable "bucket_name" {
  description = "Name of the object storage bucket/container"
  type        = string
}

variable "bucket_name_prefix" {
  description = "Prefix for bucket name (if bucket_name is not provided, will be generated)"
  type        = string
  default     = ""
}

variable "region" {
  description = "Region for the object storage bucket"
  type        = string
  default     = ""
}

variable "default_region" {
  description = "Default region fallback (used when region is not specified). Avoids hard-coding provider-specific defaults."
  type        = string
  default     = ""
}

variable "minio_endpoint" {
  description = "MinIO endpoint (used when provider_type is 'minio' and endpoint is not specified)"
  type        = string
  default     = ""
}

# Versioning
variable "versioning_enabled" {
  description = "Enable versioning for objects in the bucket"
  type        = bool
  default     = true
}

# Encryption
variable "encryption_at_rest_enabled" {
  description = "Enable encryption at rest"
  type        = bool
  default     = true
}

variable "encryption_key_id" {
  description = "KMS/encryption key ID for encryption at rest (provider-specific)"
  type        = string
  default     = ""
}

variable "encryption_algorithm" {
  description = "Encryption algorithm (e.g., AES256, aws:kms)"
  type        = string
  default     = "AES256"
}

# Lifecycle and retention policies
variable "lifecycle_rules" {
  description = "Lifecycle rules for object retention and transitions"
  type = list(object({
    id     = string
    status = string
    prefix = string
    transitions = list(object({
      days          = number
      storage_class = string
    }))
    expiration = object({
      days                         = number
      expired_object_delete_marker = bool
    })
    noncurrent_version_transitions = list(object({
      noncurrent_days = number
      storage_class   = string
    }))
    noncurrent_version_expiration = object({
      noncurrent_days = number
    })
  }))
  default = []
}

variable "retention_policy" {
  description = "Retention policy configuration"
  type = object({
    enabled = bool
    mode    = string # "Governance" or "Compliance"
    days    = number
  })
  default = {
    enabled = false
    mode    = "Governance"
    days    = 0
  }
}

# Access control
variable "public_access_block" {
  description = "Block public access to the bucket"
  type        = bool
  default     = true
}

variable "access_policy_type" {
  description = "Type of access policy: 'iam', 'rbac', 'acl', 'bucket-policy'"
  type        = string
  default     = "iam"
  validation {
    condition     = contains(["iam", "rbac", "acl", "bucket-policy"], var.access_policy_type)
    error_message = "access_policy_type must be one of: iam, rbac, acl, bucket-policy"
  }
}

variable "access_policy_config" {
  description = "Access policy configuration (provider-specific)"
  type        = map(any)
  default     = {}
}

# CORS configuration
variable "cors_rules" {
  description = "CORS rules for the bucket"
  type = list(object({
    allowed_headers = list(string)
    allowed_methods = list(string)
    allowed_origins = list(string)
    expose_headers  = list(string)
    max_age_seconds = number
  }))
  default = []
}

# Logging
variable "logging_enabled" {
  description = "Enable access logging"
  type        = bool
  default     = false
}

variable "logging_target_bucket" {
  description = "Target bucket for access logs"
  type        = string
  default     = ""
}

variable "logging_target_prefix" {
  description = "Prefix for access log objects"
  type        = string
  default     = "logs/"
}

# Tags and labels
variable "tags" {
  description = "Map of tags to apply to the bucket"
  type        = map(string)
  default     = {}
}

variable "labels" {
  description = "Map of labels to apply to the bucket (for providers that support labels)"
  type        = map(string)
  default     = {}
}

# Provider-specific configuration
variable "provider_type" {
  description = "Object storage provider: 'aws-s3', 'azure-blob', 'minio', 'generic-s3'"
  type        = string
  default     = "generic-s3"
  validation {
    condition     = contains(["aws-s3", "azure-blob", "minio", "generic-s3"], var.provider_type)
    error_message = "provider_type must be one of: aws-s3, azure-blob, minio, generic-s3"
  }
}

variable "bucket_resource_type" {
  description = "Provider-specific resource type for bucket (e.g., aws_s3_bucket, azurerm_storage_container)"
  type        = string
  default     = ""
}

variable "bucket_provider_config" {
  description = "Provider-specific configuration map for bucket resource"
  type        = map(any)
  default     = {}
}

# Endpoint configuration
variable "endpoint" {
  description = "Custom endpoint URL for S3-compatible storage (e.g., MinIO)"
  type        = string
  default     = ""
}

variable "force_path_style" {
  description = "Force path-style addressing for S3-compatible APIs"
  type        = bool
  default     = false
}

# Replication (for multi-region)
variable "replication_enabled" {
  description = "Enable cross-region replication"
  type        = bool
  default     = false
}

variable "replication_config" {
  description = "Replication configuration. Use role_arn for AWS, service_principal for Azure, or leave empty for provider-agnostic setups."
  type = object({
    role_arn            = string  # AWS-specific: IAM role ARN for replication
    service_principal   = string  # Azure-specific: Service principal for replication
    destination_bucket  = string
    destination_region  = string
    destination_endpoint = string  # Provider-agnostic: Custom endpoint for destination
    rules = list(object({
      id       = string
      status   = string
      prefix   = string
      priority = number
    }))
  })
  default = {
    role_arn            = ""
    service_principal   = ""
    destination_bucket  = ""
    destination_region  = ""
    destination_endpoint = ""
    rules               = []
  }
}

# Object lock (WORM - Write Once Read Many)
variable "object_lock_enabled" {
  description = "Enable object lock (WORM) for compliance"
  type        = bool
  default     = false
}

variable "object_lock_configuration" {
  description = "Object lock configuration"
  type = object({
    mode  = string # "Governance" or "Compliance"
    days  = number
    years = number
  })
  default = {
    mode  = "Governance"
    days  = 0
    years = 0
  }
}

# Website hosting (optional)
variable "website_enabled" {
  description = "Enable static website hosting"
  type        = bool
  default     = false
}

variable "website_config" {
  description = "Website hosting configuration"
  type = object({
    index_document = string
    error_document = string
  })
  default = {
    index_document = "index.html"
    error_document = "error.html"
  }
}

# Notification configuration
variable "notifications_enabled" {
  description = "Enable bucket notifications"
  type        = bool
  default     = false
}

variable "notification_config" {
  description = "Notification configuration (events, targets)"
  type        = map(any)
  default     = {}
}

# Performance and optimization
variable "transfer_acceleration" {
  description = "Enable transfer acceleration (AWS S3 specific)"
  type        = bool
  default     = false
}

variable "request_payer" {
  description = "Request payer configuration (BucketOwner or Requester)"
  type        = string
  default     = "BucketOwner"
}

# Additional metadata
variable "metadata" {
  description = "Additional metadata for the bucket"
  type        = map(string)
  default     = {}
}

