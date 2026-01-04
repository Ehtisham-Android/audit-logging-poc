variable "name" {
  description = "Name of the OpenSearch deployment"
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace for OpenSearch resources"
  type        = string
  default     = "default"
}

variable "deployment_mode" {
  description = "Deployment mode: 'single' or 'multi'"
  type        = string
  default     = "single"
  validation {
    condition     = contains(["single", "multi"], var.deployment_mode)
    error_message = "deployment_mode must be either 'single' or 'multi'"
  }
}

# Cluster configuration
variable "master_nodes" {
  description = "Number of dedicated master nodes (for multi-node clusters)"
  type        = number
  default     = 0
}

variable "hot_nodes" {
  description = "Number of hot nodes (for hot/warm architecture)"
  type        = number
  default     = 1
}

variable "warm_nodes" {
  description = "Number of warm nodes (for hot/warm architecture)"
  type        = number
  default     = 0
}

variable "data_nodes" {
  description = "Number of data nodes (if not using hot/warm architecture)"
  type        = number
  default     = 0
}

# OpenSearch version and image
variable "opensearch_version" {
  description = "OpenSearch version"
  type        = string
  default     = "2.11.0"
}

variable "image_repository" {
  description = "OpenSearch image repository"
  type        = string
  default     = "opensearchproject/opensearch"
}

variable "image_pull_policy" {
  description = "Image pull policy"
  type        = string
  default     = "IfNotPresent"
}

# Resource limits
variable "master_resources" {
  description = "Resource requests and limits for master nodes"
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
      cpu    = "1"
      memory = "2Gi"
    }
    limits = {
      cpu    = "2"
      memory = "4Gi"
    }
  }
}

variable "hot_node_resources" {
  description = "Resource requests and limits for hot nodes"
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

variable "warm_node_resources" {
  description = "Resource requests and limits for warm nodes"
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
      cpu    = "1"
      memory = "2Gi"
    }
    limits = {
      cpu    = "2"
      memory = "4Gi"
    }
  }
}

variable "data_node_resources" {
  description = "Resource requests and limits for data nodes"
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
  description = "HTTP port for OpenSearch"
  type        = number
  default     = 9200
}

variable "transport_port" {
  description = "Transport port for OpenSearch"
  type        = number
  default     = 9300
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

# TLS configuration
variable "tls_enabled" {
  description = "Enable TLS/SSL"
  type        = bool
  default     = true
}

variable "tls_certificate_secret" {
  description = "Name of Kubernetes secret containing TLS certificate (if not provided, self-signed will be generated)"
  type        = string
  default     = ""
}

variable "tls_key_secret" {
  description = "Name of Kubernetes secret containing TLS private key (if not provided, self-signed will be generated)"
  type        = string
  default     = ""
}

# Security and RBAC
variable "rbac_enabled" {
  description = "Enable RBAC"
  type        = bool
  default     = true
}

variable "admin_username" {
  description = "Admin username for OpenSearch"
  type        = string
  default     = "admin"
}

variable "admin_password" {
  description = "Admin password for OpenSearch (if not provided, will be auto-generated)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "create_admin_secret" {
  description = "Create Kubernetes secret for admin credentials"
  type        = bool
  default     = true
}

# Index Lifecycle Management (ILM)
variable "ilm_enabled" {
  description = "Enable Index Lifecycle Management"
  type        = bool
  default     = true
}

variable "index_prefix" {
  description = "Prefix for audit log indices"
  type        = string
  default     = "audit-logs"
}

variable "ilm_policies" {
  description = "Index Lifecycle Management policies"
  type = map(object({
    hot_phase = object({
      min_age  = string
      rollover = object({
        max_size = string
        max_age  = string
        max_docs = number
      })
    })
    warm_phase = object({
      min_age              = string
      allocate             = object({
        number_of_replicas = number
      })
      force_merge = object({
        max_num_segments = number
      })
    })
    cold_phase = object({
      min_age = string
    })
    delete_phase = object({
      min_age = string
    })
  }))
  default = {
    default = {
      hot_phase = {
        min_age = "0s"
        rollover = {
          max_size = "50gb"
          max_age  = "7d"
          max_docs = 0
        }
      }
      warm_phase = {
        min_age = "7d"
        allocate = {
          number_of_replicas = 1
        }
        force_merge = {
          max_num_segments = 1
        }
      }
      cold_phase = {
        min_age = "30d"
      }
      delete_phase = {
        min_age = "90d"
      }
    }
  }
}

# OpenSearch configuration
variable "opensearch_config" {
  description = "Additional OpenSearch configuration (merged with defaults)"
  type        = map(any)
  default     = {}
}

variable "cluster_name" {
  description = "OpenSearch cluster name"
  type        = string
  default     = ""
}

variable "discovery_seed_hosts" {
  description = "List of seed hosts for cluster discovery"
  type        = list(string)
  default     = []
}

# Security context
variable "security_context" {
  description = "Security context for OpenSearch pods"
  type = object({
    run_as_user     = number
    run_as_group    = number
    fs_group        = number
    run_as_non_root = bool
  })
  default = {
    run_as_user     = 1000
    run_as_group    = 1000
    fs_group        = 1000
    run_as_non_root = true
  }
}

# Affinity and scheduling
variable "node_selector" {
  description = "Node selector for pod placement"
  type        = map(string)
  default     = {}
}

variable "hot_node_selector" {
  description = "Node selector for hot nodes"
  type        = map(string)
  default     = {}
}

variable "warm_node_selector" {
  description = "Node selector for warm nodes"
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
    initial_delay    = 60
    period_seconds   = 30
    timeout_seconds  = 10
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
    initial_delay    = 30
    period_seconds   = 10
    timeout_seconds  = 5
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
    enabled         = bool
    min_available   = number
    max_unavailable = number
  })
  default = {
    enabled         = false
    min_available   = 1
    max_unavailable = 0
  }
}

# Monitoring
variable "monitoring_enabled" {
  description = "Enable monitoring and metrics"
  type        = bool
  default     = true
}

# JVM heap size (calculated as percentage of memory limit)
variable "heap_size_percent" {
  description = "JVM heap size as percentage of memory limit"
  type        = number
  default     = 50
  validation {
    condition     = var.heap_size_percent > 0 && var.heap_size_percent <= 100
    error_message = "heap_size_percent must be between 1 and 100"
  }
}

