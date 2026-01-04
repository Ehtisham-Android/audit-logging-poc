variable "name" {
  description = "Name of the ClickHouse deployment"
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace for ClickHouse resources"
  type        = string
  default     = "default"
}

variable "deployment_mode" {
  description = "Deployment mode: 'single' or 'cluster'"
  type        = string
  default     = "single"
  validation {
    condition     = contains(["single", "cluster"], var.deployment_mode)
    error_message = "deployment_mode must be either 'single' or 'cluster'"
  }
}

# Cluster configuration
variable "replicas" {
  description = "Number of ClickHouse replicas (for replication)"
  type        = number
  default     = 1
}

variable "shards" {
  description = "Number of shards (for cluster mode)"
  type        = number
  default     = 1
}

variable "replication_factor" {
  description = "Replication factor for distributed tables"
  type        = number
  default     = 1
}

# ClickHouse version and image
variable "clickhouse_version" {
  description = "ClickHouse version"
  type        = string
  default     = "23.12"
}

variable "image_repository" {
  description = "ClickHouse image repository"
  type        = string
  default     = "clickhouse/clickhouse-server"
}

variable "image_pull_policy" {
  description = "Image pull policy"
  type        = string
  default     = "IfNotPresent"
}

# Resource limits
variable "resources" {
  description = "Resource requests and limits for ClickHouse pods"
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

# Persistence configuration
variable "persistence_enabled" {
  description = "Enable persistent storage"
  type        = bool
  default     = true
}

variable "storage_class" {
  description = "Storage class for persistent volumes"
  type        = string
  default     = ""
}

variable "storage_size" {
  description = "Size of persistent volume per pod"
  type        = string
  default     = "100Gi"
}

variable "storage_access_mode" {
  description = "Access mode for persistent volumes"
  type        = string
  default     = "ReadWriteOnce"
}

# Network configuration
variable "http_port" {
  description = "HTTP port for ClickHouse"
  type        = number
  default     = 8123
}

variable "native_tcp_port" {
  description = "Native TCP port for ClickHouse"
  type        = number
  default     = 9000
}

variable "interserver_http_port" {
  description = "Interserver HTTP port for replication"
  type        = number
  default     = 9009
}

variable "service_type" {
  description = "Kubernetes service type (ClusterIP, NodePort, LoadBalancer)"
  type        = string
  default     = "ClusterIP"
}

variable "service_annotations" {
  description = "Annotations for the service"
  type        = map(string)
  default     = {}
}

# ClickHouse configuration
variable "clickhouse_config" {
  description = "Additional ClickHouse configuration (merged with defaults)"
  type        = map(any)
  default     = {}
}

variable "users_config" {
  description = "ClickHouse users configuration"
  type        = map(any)
  default     = {
    default = {
      password = ""
      profile = "default"
      quota   = "default"
      networks = {
        ip = ["::/0"]
      }
    }
  }
}

variable "remote_servers_config" {
  description = "Remote servers configuration for cluster mode"
  type        = map(any)
  default     = {}
}

# Security
variable "security_context" {
  description = "Security context for ClickHouse pods"
  type = object({
    run_as_user     = number
    run_as_group    = number
    fs_group        = number
    run_as_non_root = bool
  })
  default = {
    run_as_user     = 101
    run_as_group    = 101
    fs_group        = 101
    run_as_non_root = true
  }
}

# Affinity and scheduling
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

variable "affinity" {
  description = "Affinity rules for pod scheduling"
  type        = map(any)
  default     = {}
}

# Health checks
variable "liveness_probe" {
  description = "Liveness probe configuration"
  type = object({
    enabled          = bool
    initial_delay    = number
    period_seconds   = number
    timeout_seconds  = number
    failure_threshold = number
  })
  default = {
    enabled          = true
    initial_delay    = 30
    period_seconds   = 10
    timeout_seconds  = 5
    failure_threshold = 3
  }
}

variable "readiness_probe" {
  description = "Readiness probe configuration"
  type = object({
    enabled          = bool
    initial_delay    = number
    period_seconds   = number
    timeout_seconds  = number
    failure_threshold = number
  })
  default = {
    enabled          = true
    initial_delay    = 10
    period_seconds   = 5
    timeout_seconds  = 3
    failure_threshold = 3
  }
}

# Environment variables
variable "env_vars" {
  description = "Additional environment variables"
  type        = map(string)
  default     = {}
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

# Pod disruption budget
variable "pod_disruption_budget" {
  description = "Pod disruption budget configuration"
  type = object({
    enabled            = bool
    min_available      = number
    max_unavailable    = number
  })
  default = {
    enabled         = false
    min_available   = 1
    max_unavailable = 0
  }
}

# Backup configuration
variable "backup_enabled" {
  description = "Enable backup configuration"
  type        = bool
  default     = false
}

variable "backup_schedule" {
  description = "Cron schedule for backups"
  type        = string
  default     = "0 2 * * *"
}

variable "backup_retention_days" {
  description = "Number of days to retain backups"
  type        = number
  default     = 7
}

# Monitoring
variable "metrics_enabled" {
  description = "Enable Prometheus metrics endpoint"
  type        = bool
  default     = true
}

variable "metrics_port" {
  description = "Port for Prometheus metrics"
  type        = number
  default     = 9363
}

# Logging
variable "log_level" {
  description = "ClickHouse log level"
  type        = string
  default     = "information"
  validation {
    condition     = contains(["trace", "debug", "information", "warning", "error"], var.log_level)
    error_message = "log_level must be one of: trace, debug, information, warning, error"
  }
}

