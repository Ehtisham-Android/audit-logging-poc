variable "name" {
  description = "Name of the observability deployment"
  type        = string
  default     = "observability"
}

variable "namespace" {
  description = "Kubernetes namespace for observability resources"
  type        = string
  default     = "observability"
}

# Prometheus Configuration
variable "prometheus_enabled" {
  description = "Enable Prometheus for metrics collection"
  type        = bool
  default     = true
}

variable "prometheus_version" {
  description = "Prometheus version"
  type        = string
  default     = "v2.48.0"
}

variable "prometheus_image_repository" {
  description = "Prometheus image repository"
  type        = string
  default     = "prom/prometheus"
}

variable "prometheus_retention" {
  description = "Prometheus data retention period"
  type        = string
  default     = "30d"
}

variable "prometheus_storage_size" {
  description = "Storage size for Prometheus data"
  type        = string
  default     = "50Gi"
}

variable "prometheus_storage_class" {
  description = "Storage class for Prometheus persistent volume"
  type        = string
  default     = ""
}

variable "prometheus_resources" {
  description = "Resource requests and limits for Prometheus"
  type = object({
    requests = object({
      cpu    = string
      memory = string
    })
    limits = object({
      cpu    = string
      memory = string
    })
  })
  default = {
    requests = {
      cpu    = "2"
      memory = "4Gi"
    }
    limits = {
      cpu    = "4"
      memory = "8Gi"
    }
  }
}

variable "prometheus_scrape_interval" {
  description = "Default scrape interval for Prometheus"
  type        = string
  default     = "30s"
}

variable "prometheus_evaluation_interval" {
  description = "Default evaluation interval for Prometheus"
  type        = string
  default     = "30s"
}

# Grafana Configuration
variable "grafana_enabled" {
  description = "Enable Grafana for dashboards"
  type        = bool
  default     = true
}

variable "grafana_version" {
  description = "Grafana version"
  type        = string
  default     = "10.2.0"
}

variable "grafana_image_repository" {
  description = "Grafana image repository"
  type        = string
  default     = "grafana/grafana"
}

variable "grafana_admin_username" {
  description = "Grafana admin username"
  type        = string
  default     = "admin"
}

variable "grafana_admin_password" {
  description = "Grafana admin password (if not provided, will be auto-generated)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "grafana_storage_size" {
  description = "Storage size for Grafana data"
  type        = string
  default     = "10Gi"
}

variable "grafana_storage_class" {
  description = "Storage class for Grafana persistent volume"
  type        = string
  default     = ""
}

variable "grafana_resources" {
  description = "Resource requests and limits for Grafana"
  type = object({
    requests = object({
      cpu    = string
      memory = string
    })
    limits = object({
      cpu    = string
      memory = string
    })
  })
  default = {
    requests = {
      cpu    = "500m"
      memory = "512Mi"
    }
    limits = {
      cpu    = "2"
      memory = "2Gi"
    }
  }
}

variable "grafana_dashboards" {
  description = "List of Grafana dashboard configurations"
  type = list(object({
    name    = string
    content = string
  }))
  default = []
}

# Logging Configuration
variable "logging_enabled" {
  description = "Enable logging collection"
  type        = bool
  default     = true
}

variable "logging_type" {
  description = "Logging type: 'fluentd', 'fluent-bit', 'vector', 'loki'"
  type        = string
  default     = "fluent-bit"
  validation {
    condition     = contains(["fluentd", "fluent-bit", "vector", "loki"], var.logging_type)
    error_message = "logging_type must be one of: fluentd, fluent-bit, vector, loki"
  }
}

variable "logging_version" {
  description = "Logging agent version"
  type        = string
  default     = "2.2.0"
}

variable "logging_image_repository" {
  description = "Logging agent image repository"
  type        = string
  default     = "fluent/fluent-bit"
}

variable "logging_resources" {
  description = "Resource requests and limits for logging agent"
  type = object({
    requests = object({
      cpu    = string
      memory = string
    })
    limits = object({
      cpu    = string
      memory = string
    })
  })
  default = {
    requests = {
      cpu    = "100m"
      memory = "128Mi"
    }
    limits = {
      cpu    = "500m"
      memory = "512Mi"
    }
  }
}

# OpenSearch Integration
variable "opensearch_endpoint" {
  description = "OpenSearch endpoint URL (from opensearch module)"
  type        = string
  default     = ""
}

variable "opensearch_username" {
  description = "OpenSearch username"
  type        = string
  default     = "admin"
}

variable "opensearch_password" {
  description = "OpenSearch password (from opensearch module secret)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "opensearch_index_prefix" {
  description = "OpenSearch index prefix for logs"
  type        = string
  default     = "platform-logs"
}

variable "opensearch_tls_enabled" {
  description = "Whether OpenSearch uses TLS"
  type        = bool
  default     = true
}

# ClickHouse Integration
variable "clickhouse_endpoint" {
  description = "ClickHouse HTTP endpoint (from clickhouse module)"
  type        = string
  default     = ""
}

variable "clickhouse_database" {
  description = "ClickHouse database name for metrics"
  type        = string
  default     = "metrics"
}

variable "clickhouse_table" {
  description = "ClickHouse table name for metrics"
  type        = string
  default     = "prometheus_metrics"
}

# Security Configuration
variable "tls_enabled" {
  description = "Enable TLS for dashboards and endpoints"
  type        = bool
  default     = true
}

variable "tls_certificate_secret" {
  description = "Name of Kubernetes secret containing TLS certificate"
  type        = string
  default     = ""
}

variable "tls_key_secret" {
  description = "Name of Kubernetes secret containing TLS private key"
  type        = string
  default     = ""
}

variable "auth_enabled" {
  description = "Enable authentication for dashboards"
  type        = bool
  default     = true
}

variable "ingress_enabled" {
  description = "Enable ingress for external access"
  type        = bool
  default     = false
}

variable "ingress_class" {
  description = "Ingress class name"
  type        = string
  default     = "nginx"
}

variable "ingress_host" {
  description = "Ingress hostname"
  type        = string
  default     = ""
}

variable "ingress_annotations" {
  description = "Annotations for ingress"
  type        = map(string)
  default     = {}
}

# Service Configuration
variable "service_type" {
  description = "Kubernetes service type for dashboards"
  type        = string
  default     = "ClusterIP"
}

variable "grafana_port" {
  description = "Port for Grafana service"
  type        = number
  default     = 3000
}

variable "prometheus_port" {
  description = "Port for Prometheus service"
  type        = number
  default     = 9090
}

# Labels and annotations
variable "labels" {
  description = "Labels to apply to all resources"
  type        = map(string)
  default     = {}
}

variable "annotations" {
  description = "Annotations to apply to all resources"
  type        = map(string)
  default     = {}
}

# Node selector and tolerations
variable "node_selector" {
  description = "Node selector for pod placement"
  type        = map(string)
  default     = {}
}

variable "tolerations" {
  description = "Tolerations for pod scheduling"
  type = list(object({
    key      = string
    operator = string
    value    = string
    effect   = string
  }))
  default = []
}

# Additional configuration
variable "additional_scrape_configs" {
  description = "Additional Prometheus scrape configurations"
  type        = list(any)
  default     = []
}

variable "grafana_datasources" {
  description = "Additional Grafana datasource configurations"
  type        = list(any)
  default     = []
}

variable "environment_vars" {
  description = "Additional environment variables"
  type        = map(string)
  default     = {}
}

