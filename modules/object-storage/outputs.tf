# Bucket Information
output "bucket_name" {
  description = "Name of the object storage bucket/container"
  value       = local.final_bucket_name
}

output "bucket_id" {
  description = "ID of the object storage bucket/container"
  value       = local.bucket_id
}

# Endpoint
output "bucket_endpoint" {
  description = "Endpoint URL for the object storage bucket"
  value       = local.bucket_endpoint
}

output "bucket_url" {
  description = "Full URL for the bucket (S3-compatible format)"
  value       = var.provider_type == "azure-blob" ? "https://${local.bucket_endpoint}" : (
    var.endpoint != "" ? "${var.endpoint}/${local.final_bucket_name}" : (
      var.provider_type == "aws-s3" ? "https://${local.final_bucket_name}.s3.${var.region != "" ? var.region : local.default_region}.amazonaws.com" : (
        var.provider_type == "minio" ? "http://${local.bucket_endpoint}/${local.final_bucket_name}" : "https://${local.bucket_endpoint}/${local.final_bucket_name}"
      )
    )
  )
}

# Access Policy
output "access_policy_reference" {
  description = "Reference to access policy (IAM role, RBAC policy, bucket policy, or ACL)"
  value       = local.access_policy_reference
}

output "access_policy_type" {
  description = "Type of access policy (iam, rbac, acl, bucket-policy)"
  value       = var.access_policy_type
}

# Versioning
output "is_versioning_enabled" {
  description = "Whether versioning is enabled for the bucket"
  value       = var.versioning_enabled
}

output "versioning_status" {
  description = "Versioning status (Enabled or Suspended)"
  value       = local.versioning_status
}

# Encryption
output "encryption_at_rest_enabled" {
  description = "Whether encryption at rest is enabled"
  value       = var.encryption_at_rest_enabled
}

output "encryption_status" {
  description = "Encryption status"
  value       = local.encryption_status
}

output "encryption_key_id" {
  description = "Encryption key ID (if configured)"
  value       = var.encryption_key_id != "" ? var.encryption_key_id : null
}

# Lifecycle and Retention
output "lifecycle_rules_enabled" {
  description = "Whether lifecycle rules are configured"
  value       = length(var.lifecycle_rules) > 0
}

output "lifecycle_rules_count" {
  description = "Number of lifecycle rules configured"
  value       = length(var.lifecycle_rules)
}

output "retention_policy_enabled" {
  description = "Whether retention policy is enabled"
  value       = var.retention_policy.enabled
}

output "retention_policy" {
  description = "Retention policy configuration"
  value       = var.retention_policy
}

# Provider Information
output "provider_type" {
  description = "Object storage provider type"
  value       = var.provider_type
}

output "region" {
  description = "Region where the bucket is located"
  value       = var.region
}

# Object Lock (WORM)
output "object_lock_enabled" {
  description = "Whether object lock (WORM) is enabled"
  value       = var.object_lock_enabled
}

output "object_lock_configuration" {
  description = "Object lock configuration"
  value       = var.object_lock_enabled ? var.object_lock_configuration : null
}

# Replication
output "replication_enabled" {
  description = "Whether replication is enabled"
  value       = var.replication_enabled
}

# Public Access
output "public_access_block" {
  description = "Whether public access is blocked"
  value       = var.public_access_block
}

# CORS
output "cors_enabled" {
  description = "Whether CORS is configured"
  value       = length(var.cors_rules) > 0
}

output "cors_rules_count" {
  description = "Number of CORS rules configured"
  value       = length(var.cors_rules)
}

# Logging
output "logging_enabled" {
  description = "Whether access logging is enabled"
  value       = var.logging_enabled
}

output "logging_target" {
  description = "Target bucket and prefix for access logs"
  value = var.logging_enabled ? {
    bucket = var.logging_target_bucket
    prefix = var.logging_target_prefix
  } : null
}

# Connection Information
output "connection_info" {
  description = "Connection information for the object storage bucket"
  value = {
    bucket_name            = local.final_bucket_name
    bucket_endpoint        = local.bucket_endpoint
    bucket_url             = var.provider_type == "azure-blob" ? "https://${local.bucket_endpoint}" : (
      var.endpoint != "" ? "${var.endpoint}/${local.final_bucket_name}" : (
        var.provider_type == "aws-s3" ? "https://${local.final_bucket_name}.s3.${var.region != "" ? var.region : local.default_region}.amazonaws.com" : (
          var.provider_type == "minio" ? "http://${local.bucket_endpoint}/${local.final_bucket_name}" : "https://${local.bucket_endpoint}/${local.final_bucket_name}"
        )
      )
    )
    provider_type          = var.provider_type
    region                 = var.region
    versioning_enabled     = var.versioning_enabled
    encryption_enabled     = var.encryption_at_rest_enabled
    access_policy_reference = local.access_policy_reference
    access_policy_type      = var.access_policy_type
    s3_compatible           = true
  }
}

# Deployment Summary (standardized output name)
output "deployment_summary" {
  description = "Complete bucket deployment summary"
  value       = local.deployment_summary_data
}

# Complete Bucket Summary (deprecated: use deployment_summary for consistency)
output "bucket_summary" {
  description = "Complete bucket configuration summary (deprecated: use deployment_summary)"
  value       = local.deployment_summary_data
}

# Deployment Summary (standardized output name)
output "deployment_summary" {
  description = "Complete bucket deployment summary"
  value = {
    name                    = local.final_bucket_name
    endpoint                = local.bucket_endpoint
    provider_type           = var.provider_type
    region                  = var.region
    versioning_enabled      = var.versioning_enabled
    encryption_enabled      = var.encryption_at_rest_enabled
    encryption_key_id       = var.encryption_key_id != "" ? var.encryption_key_id : null
    access_policy_reference  = local.access_policy_reference
    access_policy_type       = var.access_policy_type
    lifecycle_rules_count   = length(var.lifecycle_rules)
    retention_policy_enabled = var.retention_policy.enabled
    object_lock_enabled     = var.object_lock_enabled
    replication_enabled    = var.replication_enabled
    public_access_block     = var.public_access_block
    cors_enabled            = length(var.cors_rules) > 0
    logging_enabled          = var.logging_enabled
  }
}

# S3-Compatible API Information
output "s3_compatible" {
  description = "Whether the bucket supports S3-compatible APIs"
  value       = true
}

output "s3_endpoint" {
  description = "S3-compatible endpoint URL"
  value       = local.bucket_endpoint
}

output "force_path_style" {
  description = "Whether path-style addressing is used"
  value       = var.force_path_style
}

