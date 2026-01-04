# ClickHouse Deployment Information
output "name" {
  description = "Name of the ClickHouse deployment"
  value       = var.name
}

output "namespace" {
  description = "Kubernetes namespace"
  value       = var.namespace
}

output "deployment_mode" {
  description = "Deployment mode (single or cluster)"
  value       = var.deployment_mode
}

output "replicas" {
  description = "Number of replicas"
  value       = local.statefulset_replicas
}

# HTTP Endpoint
output "http_endpoint" {
  description = "HTTP endpoint for ClickHouse"
  value       = "${kubernetes_service.clickhouse_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
}

output "http_service_name" {
  description = "Name of the HTTP service"
  value       = kubernetes_service.clickhouse_http.metadata[0].name
}

output "http_port" {
  description = "HTTP port"
  value       = var.http_port
}

output "http_url" {
  description = "Full HTTP URL"
  value       = "http://${kubernetes_service.clickhouse_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
}

# Native TCP Endpoint
output "native_tcp_endpoint" {
  description = "Native TCP endpoint for ClickHouse"
  value       = "${kubernetes_service.clickhouse_native.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.native_tcp_port}"
}

output "native_service_name" {
  description = "Name of the Native TCP service"
  value       = kubernetes_service.clickhouse_native.metadata[0].name
}

output "native_tcp_port" {
  description = "Native TCP port"
  value       = var.native_tcp_port
}

# Headless Service
output "headless_service_name" {
  description = "Name of the headless service"
  value       = kubernetes_service.clickhouse_headless.metadata[0].name
}

output "headless_service_endpoint" {
  description = "Headless service endpoint pattern"
  value       = "${var.name}-{0..${local.statefulset_replicas - 1}}.${kubernetes_service.clickhouse_headless.metadata[0].name}.${var.namespace}.svc.cluster.local"
}

# Connection Information
output "connection_info" {
  description = "Connection information for ClickHouse"
  value = {
    http_endpoint     = "${kubernetes_service.clickhouse_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
    native_tcp_endpoint = "${kubernetes_service.clickhouse_native.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.native_tcp_port}"
    http_url          = "http://${kubernetes_service.clickhouse_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
    namespace         = var.namespace
    service_type      = var.service_type
  }
}

# StatefulSet Information
output "statefulset_name" {
  description = "Name of the StatefulSet"
  value       = kubernetes_stateful_set.clickhouse.metadata[0].name
}

output "statefulset_replicas" {
  description = "Number of StatefulSet replicas"
  value       = local.statefulset_replicas
}

# Configuration
output "config_map_name" {
  description = "Name of the ConfigMap"
  value       = kubernetes_config_map.clickhouse_config.metadata[0].name
}

# Resource Information
output "resources" {
  description = "Resource requests and limits"
  value       = var.resources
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

# Cluster Configuration
output "shards" {
  description = "Number of shards"
  value       = var.shards
}

output "replication_factor" {
  description = "Replication factor"
  value       = var.replication_factor
}

# Metrics
output "metrics_enabled" {
  description = "Whether metrics are enabled"
  value       = var.metrics_enabled
}

output "metrics_port" {
  description = "Metrics port"
  value       = var.metrics_enabled ? var.metrics_port : null
}

output "metrics_endpoint" {
  description = "Prometheus metrics endpoint"
  value       = var.metrics_enabled ? "http://${kubernetes_service.clickhouse_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.metrics_port}/metrics" : null
}

# Complete Deployment Summary
output "deployment_summary" {
  description = "Complete deployment summary"
  value = {
    name                = var.name
    namespace           = var.namespace
    deployment_mode     = var.deployment_mode
    replicas            = local.statefulset_replicas
    shards              = var.shards
    replication_factor  = var.replication_factor
    http_endpoint       = "${kubernetes_service.clickhouse_http.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.http_port}"
    native_tcp_endpoint = "${kubernetes_service.clickhouse_native.metadata[0].name}.${var.namespace}.svc.cluster.local:${var.native_tcp_port}"
    persistence_enabled = var.persistence_enabled
    storage_size        = var.storage_size
    resources           = var.resources
    metrics_enabled      = var.metrics_enabled
  }
}

