# ============================================================================
# General Configuration
# ============================================================================

variable "cluster_name" {
  description = "Name of the Kubernetes cluster"
  type        = string
  default     = "onprem-cluster"
}

variable "namespace" {
  description = "Kubernetes namespace for application workloads"
  type        = string
  default     = "observability"
}

variable "labels" {
  description = "Common labels to apply to all resources"
  type        = map(string)
  default     = {}
}

# ============================================================================
# Kubernetes Bootstrap Configuration
# ============================================================================

variable "bootstrap_kubernetes" {
  description = "Whether to bootstrap Kubernetes cluster using kubeadm"
  type        = bool
  default     = false
}

variable "kubeconfig_path" {
  description = "Path to kubeconfig file (if cluster is pre-existing)"
  type        = string
  default     = ""
}

variable "kubeconfig_context" {
  description = "Kubernetes context to use"
  type        = string
  default     = ""
}

variable "kubernetes_version" {
  description = "Kubernetes version to install"
  type        = string
  default     = "v1.28.0"
}

variable "control_plane_ip" {
  description = "IP address of the control plane node"
  type        = string
  default     = ""
}

variable "cri_socket" {
  description = "Container runtime socket path"
  type        = string
  default     = "/var/run/containerd/containerd.sock"
}

variable "calico_version" {
  description = "Calico CNI version"
  type        = string
  default     = "3.26.0"
}

variable "service_cidr" {
  description = "CIDR block for Kubernetes services"
  type        = string
  default     = "10.96.0.0/12"
}

variable "pod_cidr" {
  description = "CIDR block for Kubernetes pods"
  type        = string
  default     = "10.244.0.0/16"
}

# ============================================================================
# Storage Configuration
# ============================================================================

variable "create_storage_class" {
  description = "Whether to create a default storage class using local-path-provisioner"
  type        = bool
  default     = true
}

variable "storage_class_name" {
  description = "Name of the storage class to use"
  type        = string
  default     = "local-path"
}

variable "local_path_provisioner_version" {
  description = "Version of local-path-provisioner Helm chart"
  type        = string
  default     = "0.0.24"
}

# ============================================================================
# MinIO Configuration
# ============================================================================

variable "minio_namespace" {
  description = "Kubernetes namespace for MinIO"
  type        = string
  default     = "minio"
}

variable "minio_image" {
  description = "MinIO Docker image"
  type        = string
  default     = "minio/minio"
}

variable "minio_version" {
  description = "MinIO version"
  type        = string
  default     = "RELEASE.2024-01-16T16-07-38Z"
}

variable "minio_replicas" {
  description = "Number of MinIO replicas"
  type        = number
  default     = 1
}

variable "minio_service_type" {
  description = "Kubernetes service type for MinIO (ClusterIP, NodePort, LoadBalancer)"
  type        = string
  default     = "ClusterIP"
  validation {
    condition     = contains(["ClusterIP", "NodePort", "LoadBalancer"], var.minio_service_type)
    error_message = "minio_service_type must be one of: ClusterIP, NodePort, LoadBalancer"
  }
}

variable "minio_storage_size" {
  description = "Storage size for MinIO persistent volume"
  type        = string
  default     = "100Gi"
}

variable "minio_resources" {
  description = "Resource requests and limits for MinIO"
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
      memory = "1Gi"
    }
    limits = {
      cpu    = "2"
      memory = "4Gi"
    }
  }
}

# ============================================================================
# OpenSearch Configuration
# ============================================================================

variable "opensearch_name" {
  description = "Name of the OpenSearch deployment"
  type        = string
  default     = "opensearch"
}

variable "opensearch_cluster_name" {
  description = "OpenSearch cluster name"
  type        = string
  default     = "opensearch-cluster"
}

variable "opensearch_version" {
  description = "OpenSearch version"
  type        = string
  default     = "2.11.0"
}

variable "opensearch_image_repository" {
  description = "OpenSearch image repository"
  type        = string
  default     = "opensearchproject/opensearch"
}

variable "opensearch_deployment_mode" {
  description = "OpenSearch deployment mode: 'single' or 'multi'"
  type        = string
  default     = "single"
  validation {
    condition     = contains(["single", "multi"], var.opensearch_deployment_mode)
    error_message = "opensearch_deployment_mode must be either 'single' or 'multi'"
  }
}

variable "opensearch_master_nodes" {
  description = "Number of OpenSearch master nodes"
  type        = number
  default     = 0
}

variable "opensearch_hot_nodes" {
  description = "Number of OpenSearch hot nodes"
  type        = number
  default     = 1
}

variable "opensearch_warm_nodes" {
  description = "Number of OpenSearch warm nodes"
  type        = number
  default     = 0
}

variable "opensearch_data_nodes" {
  description = "Number of OpenSearch data nodes"
  type        = number
  default     = 0
}

variable "opensearch_persistence_enabled" {
  description = "Enable persistent storage for OpenSearch"
  type        = bool
  default     = true
}

variable "opensearch_storage_size" {
  description = "Storage size per OpenSearch pod"
  type        = string
  default     = "50Gi"
}

variable "opensearch_master_resources" {
  description = "Resource requests and limits for OpenSearch master nodes"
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

variable "opensearch_hot_node_resources" {
  description = "Resource requests and limits for OpenSearch hot nodes"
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

variable "opensearch_warm_node_resources" {
  description = "Resource requests and limits for OpenSearch warm nodes"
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

variable "opensearch_rbac_enabled" {
  description = "Enable RBAC for OpenSearch"
  type        = bool
  default     = true
}

variable "opensearch_tls_enabled" {
  description = "Enable TLS for OpenSearch"
  type        = bool
  default     = false
}

# ============================================================================
# ClickHouse Configuration
# ============================================================================

variable "clickhouse_name" {
  description = "Name of the ClickHouse deployment"
  type        = string
  default     = "clickhouse"
}

variable "clickhouse_version" {
  description = "ClickHouse version"
  type        = string
  default     = "23.12"
}

variable "clickhouse_image_repository" {
  description = "ClickHouse image repository"
  type        = string
  default     = "clickhouse/clickhouse-server"
}

variable "clickhouse_deployment_mode" {
  description = "ClickHouse deployment mode: 'single' or 'cluster'"
  type        = string
  default     = "single"
  validation {
    condition     = contains(["single", "cluster"], var.clickhouse_deployment_mode)
    error_message = "clickhouse_deployment_mode must be either 'single' or 'cluster'"
  }
}

variable "clickhouse_replicas" {
  description = "Number of ClickHouse replicas"
  type        = number
  default     = 1
}

variable "clickhouse_shards" {
  description = "Number of ClickHouse shards"
  type        = number
  default     = 1
}

variable "clickhouse_replication_factor" {
  description = "ClickHouse replication factor"
  type        = number
  default     = 1
}

variable "clickhouse_persistence_enabled" {
  description = "Enable persistent storage for ClickHouse"
  type        = bool
  default     = true
}

variable "clickhouse_storage_size" {
  description = "Storage size per ClickHouse pod"
  type        = string
  default     = "100Gi"
}

variable "clickhouse_resources" {
  description = "Resource requests and limits for ClickHouse"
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

# ============================================================================
# Object Storage Configuration
# ============================================================================

variable "object_storage_bucket_name" {
  description = "Name of the object storage bucket in MinIO"
  type        = string
  default     = "artifacts"
}

variable "object_storage_versioning_enabled" {
  description = "Enable versioning for object storage bucket"
  type        = bool
  default     = true
}

variable "object_storage_encryption_enabled" {
  description = "Enable encryption at rest for object storage bucket"
  type        = bool
  default     = true
}

