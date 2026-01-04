# Object Storage Module

A cloud-agnostic Terraform module for provisioning object storage buckets/containers designed for storing large binary artifacts such as PDFs, images, and medical reports. Supports S3-compatible APIs across AWS S3, Azure Blob Storage, and MinIO.

## Overview

This module abstracts object storage creation across multiple cloud providers and on-premises solutions. It's designed with the architectural principle that **object storage is the system of record for binaries**, while databases (MongoDB, OpenSearch, SQL) store only metadata and object references.

## Architectural Principles

- **Object Storage as System of Record**: Binary artifacts are stored in object storage, not in databases
- **Database Stores References Only**: Databases store metadata and object references (URLs, keys, paths)
- **No Database-Specific Logic**: Module does not embed MongoDB GridFS or any database-specific storage
- **S3-Compatible APIs**: Standard interface across all providers
- **Production-Grade**: Versioning, encryption, lifecycle policies, and retention

## Features

- **Cloud-Agnostic Design**: Works with AWS S3, Azure Blob Storage, MinIO, and generic S3-compatible storage
- **S3-Compatible APIs**: Standard S3 API interface for all providers
- **Versioning**: Object versioning for data protection and recovery
- **Encryption at Rest**: Built-in encryption support with KMS/key management
- **Lifecycle Management**: Automated object transitions and expiration
- **Retention Policies**: Compliance and governance retention rules
- **Access Control**: IAM, RBAC, ACL, and bucket policy support
- **Object Lock (WORM)**: Write Once Read Many for compliance
- **Replication**: Cross-region replication support
- **CORS Support**: Cross-origin resource sharing configuration
- **Access Logging**: Bucket access logging for audit trails

## Usage

### Basic S3-Compatible Bucket

```hcl
module "object_storage" {
  source = "./modules/object-storage"

  bucket_name = "medical-reports"
  region      = "us-east-1"

  # Enable versioning and encryption
  versioning_enabled         = true
  encryption_at_rest_enabled = true

  # Lifecycle policy for retention
  lifecycle_rules = [{
    id     = "delete-old-reports"
    status = "Enabled"
    prefix = "reports/"
    transitions = []
    expiration = {
      days                         = 365
      expired_object_delete_marker = false
    }
    noncurrent_version_transitions = []
    noncurrent_version_expiration = {
      noncurrent_days = 90
    }
  }]

  # Access control
  public_access_block = true
  access_policy_type  = "iam"

  tags = {
    Environment = "production"
    Purpose     = "medical-reports"
  }
}
```

### AWS S3 with Lifecycle and Retention

```hcl
module "object_storage" {
  source = "./modules/object-storage"

  bucket_name = "audit-documents"
  region      = "us-east-1"
  provider_type = "aws-s3"

  # Versioning for data protection
  versioning_enabled = true

  # Encryption with KMS
  encryption_at_rest_enabled = true
  encryption_key_id          = "arn:aws:kms:us-east-1:123456789012:key/abc123"
  encryption_algorithm       = "aws:kms"

  # Lifecycle rules for cost optimization
  lifecycle_rules = [
    {
      id     = "transition-to-glacier"
      status = "Enabled"
      prefix = "archive/"
      transitions = [
        {
          days          = 30
          storage_class = "STANDARD_IA"
        },
        {
          days          = 90
          storage_class = "GLACIER"
        }
      ]
      expiration = {
        days                         = 2555  # 7 years
        expired_object_delete_marker = false
      }
      noncurrent_version_transitions = [
        {
          noncurrent_days = 30
          storage_class    = "GLACIER"
        }
      ]
      noncurrent_version_expiration = {
        noncurrent_days = 90
      }
    }
  ]

  # Retention policy for compliance
  retention_policy = {
    enabled = true
    mode    = "Compliance"
    days    = 2555  # 7 years
  }

  # Object lock for WORM
  object_lock_enabled = true
  object_lock_configuration = {
    mode  = "Compliance"
    days  = 0
    years = 7
  }

  # Access logging
  logging_enabled        = true
  logging_target_bucket  = "audit-logs"
  logging_target_prefix  = "s3-access-logs/"

  tags = {
    Environment = "production"
    Compliance  = "hipaa"
  }
}
```

### Azure Blob Storage

```hcl
module "object_storage" {
  source = "./modules/object-storage"

  bucket_name   = "medical-images"
  provider_type = "azure-blob"
  region        = "eastus"

  versioning_enabled         = true
  encryption_at_rest_enabled = true

  # Lifecycle management
  lifecycle_rules = [{
    id     = "archive-old-images"
    status = "Enabled"
    prefix = "images/"
    transitions = [
      {
        days          = 90
        storage_class = "Archive"
      }
    ]
    expiration = {
      days                         = 1825  # 5 years
      expired_object_delete_marker = false
    }
    noncurrent_version_transitions = []
    noncurrent_version_expiration = {
      noncurrent_days = 30
    }
  }]

  access_policy_type = "rbac"
}
```

### MinIO (On-Prem / Kubernetes)

```hcl
module "object_storage" {
  source = "./modules/object-storage"

  bucket_name   = "on-prem-artifacts"
  provider_type = "minio"
  endpoint      = "minio.default.svc.cluster.local:9000"
  force_path_style = true

  versioning_enabled         = true
  encryption_at_rest_enabled = true

  lifecycle_rules = [{
    id     = "cleanup-temp"
    status = "Enabled"
    prefix = "temp/"
    transitions = []
    expiration = {
      days                         = 7
      expired_object_delete_marker = true
    }
    noncurrent_version_transitions = []
    noncurrent_version_expiration = {
      noncurrent_days = 30
    }
  }]

  access_policy_type = "rbac"
}
```

## Requirements

- Terraform >= 1.6
- Provider-specific modules or resources for actual infrastructure creation
- Random provider (for bucket name generation if needed)

## Inputs

### Core Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `bucket_name` | Name of the object storage bucket/container | `string` | n/a | yes |
| `bucket_name_prefix` | Prefix for bucket name (if bucket_name not provided) | `string` | `""` | no |
| `region` | Region for the object storage bucket | `string` | `""` | no |
| `provider_type` | Object storage provider | `string` | `"generic-s3"` | no |

### Versioning

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `versioning_enabled` | Enable versioning for objects | `bool` | `true` | no |

### Encryption

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `encryption_at_rest_enabled` | Enable encryption at rest | `bool` | `true` | no |
| `encryption_key_id` | KMS/encryption key ID | `string` | `""` | no |
| `encryption_algorithm` | Encryption algorithm | `string` | `"AES256"` | no |

### Lifecycle and Retention

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `lifecycle_rules` | Lifecycle rules for object retention | `list(object)` | `[]` | no |
| `retention_policy` | Retention policy configuration | `object` | See variables.tf | no |

### Access Control

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `public_access_block` | Block public access | `bool` | `true` | no |
| `access_policy_type` | Type of access policy | `string` | `"iam"` | no |
| `access_policy_config` | Access policy configuration | `map(any)` | `{}` | no |

### Object Lock (WORM)

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `object_lock_enabled` | Enable object lock (WORM) | `bool` | `false` | no |
| `object_lock_configuration` | Object lock configuration | `object` | See variables.tf | no |

## Outputs

| Name | Description |
|------|-------------|
| `bucket_name` | Name of the object storage bucket/container |
| `bucket_endpoint` | Endpoint URL for the bucket |
| `bucket_url` | Full URL for the bucket |
| `access_policy_reference` | Reference to access policy (IAM, RBAC, etc.) |
| `is_versioning_enabled` | Whether versioning is enabled |
| `encryption_at_rest_enabled` | Whether encryption at rest is enabled |
| `connection_info` | Connection information map |
| `bucket_summary` | Complete bucket configuration summary |

## Integration with Databases

### Architectural Pattern

This module follows the principle that **object storage is the system of record for binaries**. Databases should store only metadata and object references.

### Example: MongoDB Integration

```hcl
# Object storage for medical reports
module "object_storage" {
  source = "./modules/object-storage"
  bucket_name = "medical-reports"
  # ... configuration ...
}

# MongoDB stores only metadata and object references
resource "mongodb_collection" "reports" {
  # Store object reference, not the binary
  # {
  #   "patient_id": "12345",
  #   "report_type": "lab_results",
  #   "object_key": "reports/2024/01/12345-lab-results.pdf",
  #   "bucket": "medical-reports",
  #   "size": 1024000,
  #   "content_type": "application/pdf",
  #   "uploaded_at": "2024-01-15T10:30:00Z"
  # }
}
```

### Example: OpenSearch Integration

```hcl
# Object storage for audit documents
module "object_storage" {
  source = "./modules/object-storage"
  bucket_name = "audit-documents"
  # ... configuration ...
}

# OpenSearch stores metadata and object references
# Index document:
# {
#   "audit_id": "audit-123",
#   "document_type": "compliance-report",
#   "object_key": "audits/2024/compliance-report-123.pdf",
#   "bucket": "audit-documents",
#   "storage_endpoint": "s3.us-east-1.amazonaws.com",
#   "version_id": "abc123",
#   "created_at": "2024-01-15T10:30:00Z"
# }
```

### Example: SQL Database Integration

```sql
-- SQL table stores object references, not binaries
CREATE TABLE medical_reports (
    id UUID PRIMARY KEY,
    patient_id VARCHAR(50),
    report_type VARCHAR(50),
    object_key VARCHAR(255),        -- Object storage key
    bucket_name VARCHAR(100),       -- Object storage bucket
    storage_endpoint VARCHAR(255),  -- Object storage endpoint
    file_size BIGINT,
    content_type VARCHAR(100),
    version_id VARCHAR(100),         -- For versioned objects
    uploaded_at TIMESTAMP,
    metadata JSONB
);

-- Never store binary data in the database
-- Always reference objects in object storage
```

## Lifecycle Management

### Cost Optimization Example

```hcl
lifecycle_rules = [
  {
    id     = "cost-optimization"
    status = "Enabled"
    prefix = "documents/"
    transitions = [
      {
        days          = 30
        storage_class = "STANDARD_IA"  # Infrequent Access
      },
      {
        days          = 90
        storage_class = "GLACIER"      # Archive
      },
      {
        days          = 365
        storage_class = "DEEP_ARCHIVE" # Deep Archive
      }
    ]
    expiration = {
      days                         = 2555  # 7 years retention
      expired_object_delete_marker = false
    }
    noncurrent_version_transitions = [
      {
        noncurrent_days = 30
        storage_class   = "GLACIER"
      }
    ]
    noncurrent_version_expiration = {
      noncurrent_days = 90
    }
  }
]
```

## Security Best Practices

### Encryption

```hcl
module "object_storage" {
  # ... other configuration ...

  # Always enable encryption
  encryption_at_rest_enabled = true
  encryption_key_id          = "arn:aws:kms:us-east-1:123456789012:key/abc123"
  encryption_algorithm       = "aws:kms"  # or "AES256"
}
```

### Access Control

```hcl
module "object_storage" {
  # ... other configuration ...

  # Block public access
  public_access_block = true

  # Use IAM for AWS, RBAC for Azure/Kubernetes
  access_policy_type = "iam"  # or "rbac" for Azure/K8s
}
```

### Object Lock for Compliance

```hcl
module "object_storage" {
  # ... other configuration ...

  # Enable object lock for WORM (Write Once Read Many)
  object_lock_enabled = true
  object_lock_configuration = {
    mode  = "Compliance"  # or "Governance"
    days  = 0
    years = 7  # 7-year retention for compliance
  }
}
```

## Provider-Specific Notes

### AWS S3

- Use `provider_type = "aws-s3"`
- Supports all features: versioning, encryption (KMS), lifecycle, object lock
- Access control via IAM roles and bucket policies
- Endpoint format: `s3.region.amazonaws.com`

### Azure Blob Storage

- Use `provider_type = "azure-blob"`
- Access control via RBAC
- Endpoint format: `bucketname.blob.core.windows.net`
- Lifecycle management via Azure Blob Lifecycle Management

### MinIO

- Use `provider_type = "minio"`
- S3-compatible API
- Access control via MinIO IAM policies
- Endpoint: Custom (e.g., `minio.default.svc.cluster.local:9000`)
- Supports versioning, encryption, lifecycle policies

## Design Decisions

- **Cloud-Agnostic**: Uses placeholders and variables to abstract provider differences
- **S3-Compatible**: Standard S3 API interface for all providers
- **No Database Logic**: Module does not embed database-specific storage logic
- **Reference-Only Pattern**: Assumes databases store object references, not binaries
- **Production-Grade**: Versioning, encryption, lifecycle, and retention by default
- **Security-First**: Encryption and access control enabled by default

## Notes

- This module uses `null_resource` placeholders when provider-specific resource types are not provided
- For production use, create provider-specific wrapper modules that inject actual provider resources
- Bucket names must be globally unique (for AWS S3) or unique within the account/region
- Versioning cannot be disabled once enabled (for some providers)
- Object lock requires versioning to be enabled
- Lifecycle rules apply to objects matching the prefix
- Retention policies enforce compliance and governance rules

## Anti-Patterns to Avoid

❌ **Don't store binaries in databases:**
```javascript
// BAD: Storing binary in MongoDB
{
  "patient_id": "12345",
  "report": <binary_data>  // DON'T DO THIS
}
```

✅ **Do store object references:**
```javascript
// GOOD: Storing object reference
{
  "patient_id": "12345",
  "object_key": "reports/2024/01/12345-lab-results.pdf",
  "bucket": "medical-reports",
  "endpoint": "s3.us-east-1.amazonaws.com"
}
```

❌ **Don't use GridFS for large files:**
```javascript
// BAD: Using GridFS
const bucket = new GridFSBucket(db, { bucketName: 'reports' });
```

✅ **Do use object storage:**
```javascript
// GOOD: Using object storage
const s3 = new AWS.S3();
await s3.putObject({
  Bucket: 'medical-reports',
  Key: 'reports/2024/01/12345-lab-results.pdf',
  Body: fileBuffer
});
```

## License

This module is part of a portable, cloud-agnostic observability and audit platform.

