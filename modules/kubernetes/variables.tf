variable "cluster_name" {
  description = "Name of the Kubernetes cluster"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version for the cluster"
  type        = string
  default     = "1.28"
}

variable "cluster_type" {
  description = "Type of cluster: 'managed' or 'self-hosted'"
  type        = string
  default     = "managed"
  validation {
    condition     = contains(["managed", "self-hosted"], var.cluster_type)
    error_message = "cluster_type must be either 'managed' or 'self-hosted'"
  }
}

# Network inputs (from network module)
variable "vpc_id" {
  description = "VPC/VNet ID where the cluster will be deployed"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC/VNet"
  type        = string
}

variable "subnet_ids" {
  description = "List of subnet IDs for the cluster (typically private subnets)"
  type        = list(string)
}

variable "subnet_cidrs" {
  description = "List of subnet CIDR blocks"
  type        = list(string)
  default     = []
}

# Private cluster configuration
variable "private_cluster_enabled" {
  description = "Enable private cluster mode (private API endpoint)"
  type        = bool
  default     = false
}

variable "private_cluster_endpoint" {
  description = "Private endpoint for the cluster API server"
  type        = string
  default     = ""
}

variable "public_cluster_endpoint" {
  description = "Public endpoint for the cluster API server (if private_cluster_enabled is false)"
  type        = bool
  default     = true
}

variable "public_cluster_endpoint_url" {
  description = "Explicit public endpoint URL for the cluster API server"
  type        = string
  default     = ""
}

# Node groups / pools configuration
variable "node_groups" {
  description = "Map of node group configurations"
  type = map(object({
    instance_types     = list(string)
    min_size          = number
    max_size          = number
    desired_size      = number
    disk_size         = number
    disk_type         = string
    subnet_ids        = list(string)
    labels            = map(string)
    taints            = list(object({
      key    = string
      value  = string
      effect = string
    }))
    auto_scaling_enabled = bool
    max_pods            = number
  }))
  default = {}
}

# Auto-scaling configuration
variable "cluster_autoscaler_enabled" {
  description = "Enable cluster autoscaler"
  type        = bool
  default     = false
}

variable "autoscaler_config" {
  description = "Configuration for cluster autoscaler"
  type = object({
    min_nodes = number
    max_nodes = number
    scale_down_delay_after_add    = string
    scale_down_unneeded_time      = string
    scale_down_utilization_threshold = number
  })
  default = {
    min_nodes                        = 1
    max_nodes                        = 10
    scale_down_delay_after_add       = "10m"
    scale_down_unneeded_time         = "10m"
    scale_down_utilization_threshold = 0.5
  }
}

# Kubernetes networking configuration
variable "service_cidr" {
  description = "CIDR block for Kubernetes services (must not overlap with pod_cidr or VPC CIDR)"
  type        = string
  default     = "10.96.0.0/12"
  validation {
    condition     = can(cidrhost(var.service_cidr, 0))
    error_message = "service_cidr must be a valid CIDR block (e.g., 10.96.0.0/12)"
  }
}

variable "pod_cidr" {
  description = "CIDR block for Kubernetes pods (must not overlap with service_cidr or VPC CIDR)"
  type        = string
  default     = "10.244.0.0/16"
  validation {
    condition     = can(cidrhost(var.pod_cidr, 0))
    error_message = "pod_cidr must be a valid CIDR block (e.g., 10.244.0.0/16)"
  }
}

variable "network_plugin" {
  description = "CNI network plugin (e.g., 'calico', 'flannel', 'azure', 'aws-vpc')"
  type        = string
  default     = "calico"
}

variable "network_policy" {
  description = "Enable network policies"
  type        = bool
  default     = true
}

# RBAC and security
variable "rbac_enabled" {
  description = "Enable RBAC"
  type        = bool
  default     = true
}

variable "oidc_enabled" {
  description = "Enable OIDC provider for service account IAM roles"
  type        = bool
  default     = false
}

variable "encryption_at_rest" {
  description = "Enable encryption at rest for etcd"
  type        = bool
  default     = true
}

variable "encryption_in_transit" {
  description = "Enable encryption in transit (TLS for API server)"
  type        = bool
  default     = true
}

# Addons and features
variable "addons" {
  description = "Map of addons to enable"
  type = map(object({
    enabled = bool
    version = string
  }))
  default = {}
}

variable "enable_dashboard" {
  description = "Enable Kubernetes dashboard"
  type        = bool
  default     = false
}

variable "enable_metrics_server" {
  description = "Enable metrics server"
  type        = bool
  default     = true
}

# Logging and monitoring
variable "logging_enabled" {
  description = "Enable cluster logging"
  type        = bool
  default     = true
}

variable "monitoring_enabled" {
  description = "Enable cluster monitoring"
  type        = bool
  default     = true
}

# Tags and labels
variable "tags" {
  description = "Map of tags to apply to all resources"
  type        = map(string)
  default     = {}
}

variable "cluster_labels" {
  description = "Map of labels to apply to the cluster"
  type        = map(string)
  default     = {}
}

# Provider-specific resource type variables
variable "cluster_resource_type" {
  description = "Provider-specific resource type for cluster (e.g., aws_eks_cluster, azurerm_kubernetes_cluster)"
  type        = string
  default     = ""
}

variable "node_group_resource_type" {
  description = "Provider-specific resource type for node groups (e.g., aws_eks_node_group, azurerm_kubernetes_cluster_node_pool)"
  type        = string
  default     = ""
}

variable "fargate_profile_resource_type" {
  description = "Provider-specific resource type for Fargate profiles (AWS-specific)"
  type        = string
  default     = ""
}

# Provider-specific configuration maps
variable "cluster_provider_config" {
  description = "Provider-specific configuration map for cluster resource"
  type        = map(any)
  default     = {}
}

variable "node_group_provider_config" {
  description = "Provider-specific configuration map for node group resources"
  type        = map(any)
  default     = {}
}

# Kubeconfig configuration
variable "kubeconfig_path" {
  description = "Path to save kubeconfig file (relative to module)"
  type        = string
  default     = ""
}

variable "kubeconfig_context" {
  description = "Kubeconfig context name"
  type        = string
  default     = ""
}

# Additional cluster configuration
variable "api_server_authorized_ip_ranges" {
  description = "List of authorized IP ranges for API server access (when public endpoint is enabled)"
  type        = list(string)
  default     = []
}

variable "master_authorized_networks" {
  description = "Map of authorized networks for master/control plane access"
  type = map(object({
    cidr_block = string
    display_name = string
  }))
  default = {}
}

variable "node_ssh_key" {
  description = "SSH public key for node access"
  type        = string
  default     = ""
}

variable "node_os" {
  description = "Operating system for nodes (e.g., 'linux', 'windows')"
  type        = string
  default     = "linux"
}

variable "node_os_sku" {
  description = "OS SKU for nodes (e.g., 'Ubuntu', 'Windows2019')"
  type        = string
  default     = "Ubuntu"
}

variable "default_max_pods_per_node" {
  description = "Default maximum pods per node (used when max_pods is not specified in node group). Avoids hard-coding provider-specific defaults."
  type        = number
  default     = 110
  validation {
    condition     = var.default_max_pods_per_node > 0 && var.default_max_pods_per_node <= 256
    error_message = "default_max_pods_per_node must be between 1 and 256"
  }
}

variable "default_cluster_endpoint_pattern" {
  description = "Default cluster endpoint pattern (used when endpoint is not explicitly provided). Use {cluster_name} placeholder."
  type        = string
  default     = "https://api.{cluster_name}.local"
}

