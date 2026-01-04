# Cluster Information
output "cluster_id" {
  description = "ID of the Kubernetes cluster"
  value       = local.cluster_id
}

output "cluster_name" {
  description = "Name of the Kubernetes cluster"
  value       = var.cluster_name
}

output "cluster_version" {
  description = "Kubernetes version of the cluster"
  value       = var.cluster_version
}

output "cluster_type" {
  description = "Type of cluster (managed or self-hosted)"
  value       = var.cluster_type
}

# Cluster Endpoint
output "cluster_endpoint" {
  description = "Endpoint URL for the Kubernetes API server"
  value       = local.cluster_endpoint_url
}

output "cluster_endpoint_public" {
  description = "Public endpoint URL for the Kubernetes API server"
  value       = var.public_cluster_endpoint && !var.private_cluster_enabled ? local.cluster_endpoint_url : null
}

output "cluster_endpoint_private" {
  description = "Private endpoint URL for the Kubernetes API server"
  value       = var.private_cluster_enabled ? local.cluster_endpoint_url : null
}

output "private_cluster_enabled" {
  description = "Whether private cluster mode is enabled"
  value       = var.private_cluster_enabled
}

# Kubeconfig
output "kubeconfig" {
  description = "Kubeconfig content for the cluster"
  value       = local.kubeconfig_content
  sensitive   = true
}

output "kubeconfig_path" {
  description = "Path to the kubeconfig file (if saved)"
  value       = var.kubeconfig_path != "" ? var.kubeconfig_path : null
}

output "kubeconfig_context" {
  description = "Kubeconfig context name"
  value       = local.kubeconfig_context_name
}

# Network Information
output "vpc_id" {
  description = "VPC/VNet ID where the cluster is deployed"
  value       = var.vpc_id
}

output "subnet_ids" {
  description = "List of subnet IDs used by the cluster"
  value       = var.subnet_ids
}

output "subnet_cidrs" {
  description = "List of subnet CIDR blocks"
  value       = var.subnet_cidrs
}

# Node Groups
output "node_group_ids" {
  description = "Map of node group names to their IDs"
  value       = local.node_group_ids
}

output "node_groups" {
  description = "Map of node group configurations"
  value       = local.node_groups_with_defaults
}

# Auto-scaling
output "cluster_autoscaler_enabled" {
  description = "Whether cluster autoscaler is enabled"
  value       = var.cluster_autoscaler_enabled
}

output "autoscaler_config" {
  description = "Cluster autoscaler configuration"
  value       = var.autoscaler_config
}

# Kubernetes Networking
output "service_cidr" {
  description = "CIDR block for Kubernetes services"
  value       = var.service_cidr
}

output "pod_cidr" {
  description = "CIDR block for Kubernetes pods"
  value       = var.pod_cidr
}

output "network_plugin" {
  description = "CNI network plugin used"
  value       = var.network_plugin
}

output "network_policy_enabled" {
  description = "Whether network policies are enabled"
  value       = var.network_policy
}

# Security
output "rbac_enabled" {
  description = "Whether RBAC is enabled"
  value       = var.rbac_enabled
}

output "oidc_enabled" {
  description = "Whether OIDC provider is enabled"
  value       = var.oidc_enabled
}

output "encryption_at_rest" {
  description = "Whether encryption at rest is enabled"
  value       = var.encryption_at_rest
}

output "encryption_in_transit" {
  description = "Whether encryption in transit is enabled"
  value       = var.encryption_in_transit
}

# Addons
output "addons" {
  description = "Map of enabled addons"
  value = {
    for k, v in var.addons : k => v if v.enabled
  }
}

# Cluster Configuration Summary
output "cluster_config" {
  description = "Complete cluster configuration map"
  value = {
    id                      = local.cluster_id
    name                    = var.cluster_name
    version                 = var.cluster_version
    type                    = var.cluster_type
    endpoint                = local.cluster_endpoint_url
    private_cluster         = var.private_cluster_enabled
    vpc_id                  = var.vpc_id
    subnet_ids              = var.subnet_ids
    service_cidr            = var.service_cidr
    pod_cidr                = var.pod_cidr
    network_plugin          = var.network_plugin
    network_policy          = var.network_policy
    rbac_enabled            = var.rbac_enabled
    encryption_at_rest      = var.encryption_at_rest
    encryption_in_transit   = var.encryption_in_transit
    autoscaler_enabled      = var.cluster_autoscaler_enabled
    node_group_count        = length(var.node_groups)
    node_group_ids          = local.node_group_ids
  }
}

# Connection Information
output "connection_info" {
  description = "Information needed to connect to the cluster"
  value = {
    cluster_name    = var.cluster_name
    endpoint        = local.cluster_endpoint_url
    kubeconfig_path = var.kubeconfig_path != "" ? var.kubeconfig_path : null
    context         = local.kubeconfig_context_name
  }
  sensitive = false
}

# Deployment Summary (standardized output name)
output "deployment_summary" {
  description = "Complete cluster deployment summary"
  value = {
    id                      = local.cluster_id
    name                    = var.cluster_name
    version                 = var.cluster_version
    type                    = var.cluster_type
    endpoint                = local.cluster_endpoint_url
    private_cluster         = var.private_cluster_enabled
    vpc_id                  = var.vpc_id
    subnet_ids              = var.subnet_ids
    service_cidr            = var.service_cidr
    pod_cidr                = var.pod_cidr
    network_plugin          = var.network_plugin
    network_policy          = var.network_policy
    rbac_enabled            = var.rbac_enabled
    encryption_at_rest      = var.encryption_at_rest
    encryption_in_transit   = var.encryption_in_transit
    autoscaler_enabled      = var.cluster_autoscaler_enabled
    node_group_count        = length(var.node_groups)
    node_group_ids          = local.node_group_ids
  }
}

