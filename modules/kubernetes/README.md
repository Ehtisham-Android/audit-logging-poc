# Kubernetes Module

A cloud-agnostic Terraform module for provisioning Kubernetes clusters (managed or self-hosted) with node groups, auto-scaling, and private cluster support.

## Overview

This module abstracts Kubernetes cluster creation across multiple cloud providers (AWS EKS, Azure AKS, GKE, On-Prem) by using variables and placeholders. Provider-specific implementations should be injected through module composition or by passing provider-specific resource types and configurations.

## Features

- **Cloud-Agnostic Design**: Works with AWS EKS, Azure AKS, GKE, and On-Prem through variable injection
- **Managed and Self-Hosted**: Supports both managed and self-hosted cluster types
- **Node Groups/Pools**: Configurable node groups with instance types, sizing, and placement
- **Auto-Scaling**: Built-in support for cluster autoscaler
- **Private Cluster Mode**: Optional private API endpoint configuration
- **Network Integration**: Accepts outputs from the network module
- **Security-First**: RBAC, encryption at rest/in-transit, OIDC support
- **Production-Ready**: Comprehensive logging, monitoring, and addon support

## Usage

### Basic Example with Network Module

```hcl
module "network" {
  source = "./modules/network"

  name_prefix = "prod"
  vpc_cidr    = "10.0.0.0/16"

  availability_zones = ["us-east-1a", "us-east-1b"]
  
  public_subnet_cidrs = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]

  private_subnet_cidrs = [
    "10.0.11.0/24",
    "10.0.12.0/24"
  ]
}

module "kubernetes" {
  source = "./modules/kubernetes"

  cluster_name    = "prod-cluster"
  cluster_version = "1.28"
  cluster_type   = "managed"

  # Network inputs from network module
  vpc_id      = module.network.vpc_id
  vpc_cidr    = module.network.vpc_cidr_block
  subnet_ids  = module.network.private_subnet_ids
  subnet_cidrs = module.network.private_subnet_cidrs

  # Node groups
  node_groups = {
    main = {
      instance_types     = ["t3.medium"]
      min_size          = 2
      max_size          = 10
      desired_size      = 3
      disk_size         = 50
      disk_type         = "gp3"
      subnet_ids        = [] # Uses var.subnet_ids if empty
      labels            = {}
      taints            = []
      auto_scaling_enabled = true
      max_pods          = 110
    }
    gpu = {
      instance_types     = ["g4dn.xlarge"]
      min_size          = 0
      max_size          = 5
      desired_size      = 1
      disk_size         = 100
      disk_type         = "gp3"
      subnet_ids        = []
      labels            = {
        "node-type" = "gpu"
      }
      taints = [{
        key    = "nvidia.com/gpu"
        value  = "true"
        effect = "NO_SCHEDULE"
      }]
      auto_scaling_enabled = true
      max_pods          = 110
    }
  }

  # Auto-scaling
  cluster_autoscaler_enabled = true

  # Private cluster
  private_cluster_enabled = true

  # Networking
  service_cidr = "10.96.0.0/12"
  pod_cidr     = "10.244.0.0/16"
  network_plugin = "calico"

  # Security
  rbac_enabled         = true
  encryption_at_rest   = true
  encryption_in_transit = true

  tags = {
    Environment = "production"
    Team        = "platform"
  }
}
```

### With Provider-Specific Resources

This module is designed to work with provider-specific modules. For example, with AWS EKS:

```hcl
# In a provider-specific wrapper module
module "aws_kubernetes" {
  source = "../kubernetes"

  cluster_name    = "prod-cluster"
  cluster_version = "1.28"
  # ... other variables ...

  # Inject AWS-specific resource types
  cluster_resource_type     = "aws_eks_cluster"
  node_group_resource_type  = "aws_eks_node_group"
  fargate_profile_resource_type = "aws_eks_fargate_profile"
}
```

## Requirements

- Terraform >= 1.6
- Provider-specific modules or resources for actual infrastructure creation
- Network module outputs (or equivalent network configuration)

## Inputs

### Core Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `cluster_name` | Name of the Kubernetes cluster | `string` | n/a | yes |
| `cluster_version` | Kubernetes version for the cluster | `string` | `"1.28"` | no |
| `cluster_type` | Type of cluster: 'managed' or 'self-hosted' | `string` | `"managed"` | no |

### Network Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `vpc_id` | VPC/VNet ID where the cluster will be deployed | `string` | n/a | yes |
| `vpc_cidr` | CIDR block of the VPC/VNet | `string` | n/a | yes |
| `subnet_ids` | List of subnet IDs for the cluster | `list(string)` | n/a | yes |
| `subnet_cidrs` | List of subnet CIDR blocks | `list(string)` | `[]` | no |

### Private Cluster Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `private_cluster_enabled` | Enable private cluster mode | `bool` | `false` | no |
| `private_cluster_endpoint` | Private endpoint for the cluster API server | `string` | `""` | no |
| `public_cluster_endpoint` | Enable public endpoint | `bool` | `true` | no |

### Node Groups

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `node_groups` | Map of node group configurations | `map(object)` | `{}` | no |

Node group object structure:
- `instance_types`: List of instance types
- `min_size`: Minimum number of nodes
- `max_size`: Maximum number of nodes
- `desired_size`: Desired number of nodes
- `disk_size`: Disk size in GB
- `disk_type`: Disk type
- `subnet_ids`: Subnet IDs (uses var.subnet_ids if empty)
- `labels`: Map of node labels
- `taints`: List of taint objects
- `auto_scaling_enabled`: Enable auto-scaling for this node group
- `max_pods`: Maximum pods per node

### Auto-Scaling

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `cluster_autoscaler_enabled` | Enable cluster autoscaler | `bool` | `false` | no |
| `autoscaler_config` | Configuration for cluster autoscaler | `object` | See variables.tf | no |

### Kubernetes Networking

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `service_cidr` | CIDR block for Kubernetes services | `string` | `"10.96.0.0/12"` | no |
| `pod_cidr` | CIDR block for Kubernetes pods | `string` | `"10.244.0.0/16"` | no |
| `network_plugin` | CNI network plugin | `string` | `"calico"` | no |
| `network_policy` | Enable network policies | `bool` | `true` | no |

### Security

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `rbac_enabled` | Enable RBAC | `bool` | `true` | no |
| `oidc_enabled` | Enable OIDC provider | `bool` | `false` | no |
| `encryption_at_rest` | Enable encryption at rest | `bool` | `true` | no |
| `encryption_in_transit` | Enable encryption in transit | `bool` | `true` | no |

### Provider-Specific

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `cluster_resource_type` | Provider-specific resource type for cluster | `string` | `""` | no |
| `node_group_resource_type` | Provider-specific resource type for node groups | `string` | `""` | no |
| `cluster_provider_config` | Provider-specific configuration for cluster | `map(any)` | `{}` | no |
| `node_group_provider_config` | Provider-specific configuration for node groups | `map(any)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `cluster_id` | ID of the Kubernetes cluster |
| `cluster_name` | Name of the Kubernetes cluster |
| `cluster_version` | Kubernetes version of the cluster |
| `cluster_endpoint` | Endpoint URL for the Kubernetes API server |
| `cluster_endpoint_public` | Public endpoint URL (if enabled) |
| `cluster_endpoint_private` | Private endpoint URL (if enabled) |
| `kubeconfig` | Kubeconfig content for the cluster (sensitive) |
| `kubeconfig_path` | Path to the kubeconfig file (if saved) |
| `kubeconfig_context` | Kubeconfig context name |
| `vpc_id` | VPC/VNet ID where the cluster is deployed |
| `subnet_ids` | List of subnet IDs used by the cluster |
| `node_group_ids` | Map of node group names to their IDs |
| `cluster_autoscaler_enabled` | Whether cluster autoscaler is enabled |
| `cluster_config` | Complete cluster configuration map |
| `connection_info` | Information needed to connect to the cluster |

## Network Module Integration

This module is designed to work seamlessly with the network module:

```hcl
module "network" {
  source = "./modules/network"
  # ... network configuration ...
}

module "kubernetes" {
  source = "./modules/kubernetes"

  # Use network module outputs
  vpc_id      = module.network.vpc_id
  vpc_cidr    = module.network.vpc_cidr_block
  subnet_ids  = module.network.private_subnet_ids
  subnet_cidrs = module.network.private_subnet_cidrs

  # ... rest of configuration ...
}
```

## Node Group Configuration

Node groups support flexible configuration:

```hcl
node_groups = {
  general = {
    instance_types     = ["t3.medium", "t3.large"]
    min_size          = 2
    max_size          = 10
    desired_size      = 3
    disk_size         = 50
    disk_type         = "gp3"
    subnet_ids        = [] # Uses var.subnet_ids
    labels            = {
      "node-type" = "general"
    }
    taints            = []
    auto_scaling_enabled = true
    max_pods          = 110
  }
  spot = {
    instance_types     = ["t3.medium"]
    min_size          = 0
    max_size          = 20
    desired_size      = 5
    disk_size         = 50
    disk_type         = "gp3"
    labels            = {
      "node-type" = "spot"
    }
    taints = [{
      key    = "spot"
      value  = "true"
      effect = "NO_SCHEDULE"
    }]
    auto_scaling_enabled = true
    max_pods          = 110
  }
}
```

## Private Cluster Mode

Enable private cluster mode for enhanced security:

```hcl
module "kubernetes" {
  # ... other configuration ...

  private_cluster_enabled = true
  public_cluster_endpoint = false

  # Optional: Authorized IP ranges for API access
  api_server_authorized_ip_ranges = [
    "10.0.0.0/8",  # Corporate network
    "203.0.113.0/24" # VPN range
  ]
}
```

## Auto-Scaling

Configure cluster autoscaler:

```hcl
module "kubernetes" {
  # ... other configuration ...

  cluster_autoscaler_enabled = true

  autoscaler_config = {
    min_nodes                        = 2
    max_nodes                        = 50
    scale_down_delay_after_add       = "10m"
    scale_down_unneeded_time         = "10m"
    scale_down_utilization_threshold = 0.5
  }
}
```

## Kubeconfig

The module generates kubeconfig content and optionally saves it to a file:

```hcl
module "kubernetes" {
  # ... other configuration ...

  kubeconfig_path = "./kubeconfig"
  kubeconfig_context = "prod-cluster"
}

# Use the kubeconfig
output "kubeconfig" {
  value     = module.kubernetes.kubeconfig
  sensitive = true
}
```

## Architecture

The module creates the following Kubernetes components:

1. **Kubernetes Cluster**: Main cluster resource (managed or self-hosted)
2. **Node Groups/Pools**: Worker node groups with configurable sizing
3. **Cluster Autoscaler**: Optional auto-scaling for node groups
4. **OIDC Provider**: Optional OIDC provider for service account IAM roles
5. **Addons**: Optional cluster addons (dashboard, metrics server, etc.)

## Design Decisions

- **Cloud-Agnostic**: Uses placeholders and variables to abstract provider differences
- **Network Integration**: Designed to work with the network module outputs
- **Flexible Node Groups**: Supports multiple node groups with different configurations
- **Security-First**: Encryption, RBAC, and private cluster support by default
- **Production-Ready**: Comprehensive logging, monitoring, and addon support

## Notes

- This module uses `null_resource` placeholders when provider-specific resource types are not provided
- For production use, create provider-specific wrapper modules that inject actual provider resources
- The module assumes subnet IDs are provided from the network module or equivalent
- Private cluster mode requires appropriate network configuration (private endpoints, authorized networks)
- Kubeconfig generation is provider-specific and should be handled by provider-specific modules

## License

This module is part of a portable, cloud-agnostic observability and audit platform.

