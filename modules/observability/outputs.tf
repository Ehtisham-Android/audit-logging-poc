# Observability Deployment Information
output "name" {
  description = "Name of the observability deployment"
  value       = var.name
}

output "namespace" {
  description = "Kubernetes namespace"
  value       = var.namespace
}

# Prometheus Outputs
output "prometheus_enabled" {
  description = "Whether Prometheus is enabled"
  value       = var.prometheus_enabled
}

output "prometheus_endpoint" {
  description = "Prometheus endpoint URL"
  value       = var.prometheus_enabled ? "${kubernetes_service.prometheus[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.prometheus_port}" : null
}

output "prometheus_url" {
  description = "Full Prometheus URL"
  value       = var.prometheus_enabled ? "http://${kubernetes_service.prometheus[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.prometheus_port}" : null
}

output "prometheus_service_name" {
  description = "Name of the Prometheus service"
  value       = var.prometheus_enabled ? kubernetes_service.prometheus[0].metadata[0].name : null
}

# Grafana Outputs
output "grafana_enabled" {
  description = "Whether Grafana is enabled"
  value       = var.grafana_enabled
}

output "grafana_endpoint" {
  description = "Grafana endpoint URL"
  value       = var.grafana_enabled ? "${kubernetes_service.grafana[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.grafana_port}" : null
}

output "grafana_url" {
  description = "Full Grafana URL"
  value       = var.grafana_enabled ? "${var.tls_enabled ? "https" : "http"}://${kubernetes_service.grafana[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.grafana_port}" : null
}

output "grafana_service_name" {
  description = "Name of the Grafana service"
  value       = var.grafana_enabled ? kubernetes_service.grafana[0].metadata[0].name : null
}

output "grafana_admin_username" {
  description = "Grafana admin username"
  value       = var.grafana_enabled ? var.grafana_admin_username : null
}

output "grafana_admin_password" {
  description = "Grafana admin password (from secret)"
  value       = var.grafana_enabled ? (var.grafana_admin_password != "" ? var.grafana_admin_password : random_password.grafana_password[0].result) : null
  sensitive   = true
}

output "grafana_secret_name" {
  description = "Name of the Kubernetes secret containing Grafana credentials"
  value       = var.grafana_enabled ? kubernetes_secret.grafana_credentials[0].metadata[0].name : null
}

output "grafana_ingress_url" {
  description = "Grafana ingress URL (if ingress is enabled)"
  value       = var.grafana_enabled && var.ingress_enabled ? "https://${var.ingress_host}" : null
}

# Logging Outputs
output "logging_enabled" {
  description = "Whether logging is enabled"
  value       = var.logging_enabled
}

output "logging_type" {
  description = "Type of logging agent"
  value       = var.logging_enabled ? var.logging_type : null
}

# Integration Information
output "opensearch_integration" {
  description = "OpenSearch integration information"
  value = var.opensearch_endpoint != "" ? {
    endpoint      = var.opensearch_endpoint
    index_prefix  = var.opensearch_index_prefix
    tls_enabled   = var.opensearch_tls_enabled
    username      = var.opensearch_username
  } : null
}

output "clickhouse_integration" {
  description = "ClickHouse integration information"
  value = var.clickhouse_endpoint != "" ? {
    endpoint = var.clickhouse_endpoint
    database = var.clickhouse_database
    table    = var.clickhouse_table
  } : null
}

# Connection Information
output "connection_info" {
  description = "Connection information for observability stack"
  value = {
    prometheus = var.prometheus_enabled ? {
      endpoint = "${kubernetes_service.prometheus[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.prometheus_port}"
      url      = "http://${kubernetes_service.prometheus[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.prometheus_port}"
    } : null
    grafana = var.grafana_enabled ? {
      endpoint = "${kubernetes_service.grafana[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.grafana_port}"
      url      = "${var.tls_enabled ? "https" : "http"}://${kubernetes_service.grafana[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.grafana_port}"
      ingress_url = var.ingress_enabled ? "https://${var.ingress_host}" : null
      admin_username = var.grafana_admin_username
    } : null
    logging = var.logging_enabled ? {
      type = var.logging_type
    } : null
    opensearch = var.opensearch_endpoint != "" ? {
      endpoint     = var.opensearch_endpoint
      index_prefix = var.opensearch_index_prefix
    } : null
    clickhouse = var.clickhouse_endpoint != "" ? {
      endpoint = var.clickhouse_endpoint
      database = var.clickhouse_database
    } : null
  }
}

# Complete Deployment Summary
output "deployment_summary" {
  description = "Complete observability deployment summary"
  value = {
    name            = var.name
    namespace       = var.namespace
    prometheus_enabled = var.prometheus_enabled
    grafana_enabled = var.grafana_enabled
    logging_enabled = var.logging_enabled
    prometheus_endpoint = var.prometheus_enabled ? "${kubernetes_service.prometheus[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.prometheus_port}" : null
    grafana_endpoint = var.grafana_enabled ? "${kubernetes_service.grafana[0].metadata[0].name}.${var.namespace}.svc.cluster.local:${var.grafana_port}" : null
    grafana_ingress_url = var.grafana_enabled && var.ingress_enabled ? "https://${var.ingress_host}" : null
    tls_enabled     = var.tls_enabled
    ingress_enabled = var.ingress_enabled
    opensearch_configured = var.opensearch_endpoint != ""
    clickhouse_configured = var.clickhouse_endpoint != ""
  }
}

