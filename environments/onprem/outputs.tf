# ============================================================================
# Cluster Information
# ============================================================================

output "cluster_name" {
  description = "Name of the Kubernetes cluster"
  value       = var.cluster_name
}

output "namespace" {
  description = "Application namespace"
  value       = var.namespace
}

# ============================================================================
# Kubernetes Configuration
# ============================================================================

output "kubeconfig_path" {
  description = "Path to kubeconfig file"
  value       = var.kubeconfig_path != "" ? var.kubeconfig_path : "~/.kube/config"
}

output "kubeconfig_context" {
  description = "Kubernetes context name"
  value       = var.kubeconfig_context != "" ? var.kubeconfig_context : var.cluster_name
}

# ============================================================================
# Storage
# ============================================================================

output "storage_class_name" {
  description = "Name of the default storage class"
  value       = var.storage_class_name
}

# ============================================================================
# MinIO Object Storage
# ============================================================================

output "minio_namespace" {
  description = "MinIO namespace"
  value       = kubernetes_namespace.minio.metadata[0].name
}

output "minio_endpoint" {
  description = "MinIO API endpoint"
  value       = "minio.${kubernetes_namespace.minio.metadata[0].name}.svc.cluster.local:9000"
}

output "minio_console_endpoint" {
  description = "MinIO Console endpoint"
  value       = "minio-console.${kubernetes_namespace.minio.metadata[0].name}.svc.cluster.local:9001"
}

output "minio_root_user" {
  description = "MinIO root user"
  value       = random_password.minio_root_user.result
  sensitive   = true
}

output "minio_root_password" {
  description = "MinIO root password"
  value       = random_password.minio_root_password.result
  sensitive   = true
}

output "minio_credentials_secret" {
  description = "Name of the Kubernetes secret containing MinIO credentials"
  value       = kubernetes_secret.minio_credentials.metadata[0].name
}

# ============================================================================
# OpenSearch
# ============================================================================

output "opensearch_name" {
  description = "OpenSearch deployment name"
  value       = module.opensearch.name
}

output "opensearch_cluster_name" {
  description = "OpenSearch cluster name"
  value       = module.opensearch.cluster_name
}

output "opensearch_http_endpoint" {
  description = "OpenSearch HTTP endpoint"
  value       = module.opensearch.endpoint
}

output "opensearch_namespace" {
  description = "OpenSearch namespace"
  value       = module.opensearch.namespace
}

# ============================================================================
# ClickHouse
# ============================================================================

output "clickhouse_name" {
  description = "ClickHouse deployment name"
  value       = module.clickhouse.name
}

output "clickhouse_http_endpoint" {
  description = "ClickHouse HTTP endpoint"
  value       = module.clickhouse.http_endpoint
}

output "clickhouse_native_endpoint" {
  description = "ClickHouse Native TCP endpoint"
  value       = module.clickhouse.native_tcp_endpoint
}

output "clickhouse_namespace" {
  description = "ClickHouse namespace"
  value       = module.clickhouse.namespace
}

# ============================================================================
# Object Storage
# ============================================================================

output "object_storage_bucket_name" {
  description = "Object storage bucket name"
  value       = module.object_storage.bucket_name
}

output "object_storage_endpoint" {
  description = "Object storage endpoint"
  value       = module.object_storage.bucket_endpoint
}

# ============================================================================
# Connection Information
# ============================================================================

output "connection_info" {
  description = "Connection information for all services"
  value = {
    cluster = {
      name    = var.cluster_name
      context = var.kubeconfig_context != "" ? var.kubeconfig_context : var.cluster_name
    }
    minio = {
      endpoint        = "minio.${kubernetes_namespace.minio.metadata[0].name}.svc.cluster.local:9000"
      console_endpoint = "minio-console.${kubernetes_namespace.minio.metadata[0].name}.svc.cluster.local:9001"
      namespace       = kubernetes_namespace.minio.metadata[0].name
      credentials_secret = kubernetes_secret.minio_credentials.metadata[0].name
    }
    opensearch = {
      endpoint  = module.opensearch.endpoint
      namespace = module.opensearch.namespace
    }
    clickhouse = {
      http_endpoint    = module.clickhouse.http_endpoint
      native_endpoint  = module.clickhouse.native_tcp_endpoint
      namespace        = module.clickhouse.namespace
    }
    object_storage = {
      bucket_name = module.object_storage.bucket_name
      endpoint    = module.object_storage.bucket_endpoint
    }
  }
  sensitive = false
}

