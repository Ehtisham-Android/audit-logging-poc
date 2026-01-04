# OpenSearch Deployment Information
output "name" {
  description = "Name of the OpenSearch deployment"
  value       = var.name
}

output "namespace" {
  description = "Kubernetes namespace"
  value       = var.namespace
}

output "cluster_name" {
  description = "OpenSearch cluster name"
  value       = local.cluster_name
}

output "deployment_mode" {
  description = "Deployment mode (single or multi)"
  value       = var.deployment_mode
}

# Endpoint
output "endpoint" {
  description = "OpenSearch HTTP endpoint"
  value       = "${kubernetes_service.opensearch_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
}

output "endpoint_url" {
  description = "Full OpenSearch HTTP URL"
  value       = "${var.tls_enabled ? "https" : "http"}://${kubernetes_service.opensearch_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
}

output "service_name" {
  description = "Name of the HTTP service"
  value       = kubernetes_service.opensearch_http.metadata[0].name
}

output "http_port" {
  description = "HTTP port"
  value       = var.http_port
}

output "transport_port" {
  description = "Transport port"
  value       = var.transport_port
}

# Credentials (from secret, not stored in plaintext)
output "admin_username" {
  description = "Admin username for OpenSearch"
  value       = var.admin_username
}

output "admin_password" {
  description = "Admin password for OpenSearch (retrieved from secret)"
  value       = local.admin_password
  sensitive   = true
}

output "admin_secret_name" {
  description = "Name of the Kubernetes secret containing admin credentials"
  value       = var.create_admin_secret ? kubernetes_secret.admin_credentials[0].metadata[0].name : null
}

# Index prefix
output "index_prefix" {
  description = "Prefix for audit log indices"
  value       = var.index_prefix
}

# TLS Configuration
output "tls_enabled" {
  description = "Whether TLS is enabled"
  value       = var.tls_enabled
}

# RBAC Configuration
output "rbac_enabled" {
  description = "Whether RBAC is enabled"
  value       = var.rbac_enabled
}

# ILM Configuration
output "ilm_enabled" {
  description = "Whether Index Lifecycle Management is enabled"
  value       = var.ilm_enabled
}

output "ilm_policies" {
  description = "ILM policy names"
  value       = var.ilm_enabled ? keys(var.ilm_policies) : []
}

# Node Information
output "master_nodes" {
  description = "Number of master nodes"
  value       = var.master_nodes
}

output "hot_nodes" {
  description = "Number of hot nodes"
  value       = var.hot_nodes
}

output "warm_nodes" {
  description = "Number of warm nodes"
  value       = var.warm_nodes
}

output "total_nodes" {
  description = "Total number of nodes"
  value       = local.total_nodes
}

# Headless Service
output "headless_service_name" {
  description = "Name of the headless service"
  value       = kubernetes_service.opensearch_headless.metadata[0].name
}

output "headless_service_endpoint" {
  description = "Headless service endpoint pattern"
  value       = "${var.name}-{0..${local.total_nodes - 1}}.${kubernetes_service.opensearch_headless.metadata[0].name}.${var.namespace}.svc.cluster.local"
}

# Connection Information
output "connection_info" {
  description = "Connection information for OpenSearch"
  value = {
    endpoint        = "${kubernetes_service.opensearch_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
    endpoint_url    = "${var.tls_enabled ? "https" : "http"}://${kubernetes_service.opensearch_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
    namespace       = var.namespace
    service_type    = var.service_type
    tls_enabled     = var.tls_enabled
    rbac_enabled    = var.rbac_enabled
    index_prefix    = var.index_prefix
    admin_secret    = var.create_admin_secret ? kubernetes_secret.admin_credentials[0].metadata[0].name : null
  }
  sensitive = false
}

# StatefulSet Information
output "statefulset_names" {
  description = "Names of the StatefulSets"
  value = {
    master = var.deployment_mode == "multi" && var.master_nodes > 0 ? kubernetes_stateful_set.master[0].metadata[0].name : null
    hot    = var.hot_nodes > 0 ? kubernetes_stateful_set.hot[0].metadata[0].name : null
    warm   = var.warm_nodes > 0 ? kubernetes_stateful_set.warm[0].metadata[0].name : null
  }
}

# Persistence Information
output "persistence_enabled" {
  description = "Whether persistence is enabled"
  value       = var.persistence_enabled
}

output "storage_size" {
  description = "Storage size per pod"
  value       = var.storage_size
}

output "storage_class" {
  description = "Storage class used"
  value       = var.storage_class != "" ? var.storage_class : "default"
}

# Complete Deployment Summary
output "deployment_summary" {
  description = "Complete deployment summary"
  value = {
    name             = var.name
    namespace        = var.namespace
    cluster_name     = local.cluster_name
    deployment_mode  = var.deployment_mode
    endpoint         = "${kubernetes_service.opensearch_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
    endpoint_url     = "${var.tls_enabled ? "https" : "http"}://${kubernetes_service.opensearch_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
    master_nodes     = var.master_nodes
    hot_nodes        = var.hot_nodes
    warm_nodes       = var.warm_nodes
    total_nodes      = local.total_nodes
    tls_enabled      = var.tls_enabled
    rbac_enabled     = var.rbac_enabled
    ilm_enabled      = var.ilm_enabled
    index_prefix     = var.index_prefix
    persistence_enabled = var.persistence_enabled
    storage_size     = var.storage_size
  }
}

