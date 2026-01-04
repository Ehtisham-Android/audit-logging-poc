# OpenSearch Module

A Kubernetes-native Terraform module for deploying OpenSearch optimized for audit logging workloads. Supports single-node and multi-node clusters with hot/warm architecture, TLS, RBAC, and Index Lifecycle Management.

## Overview

This module provides a cloud-agnostic OpenSearch deployment on Kubernetes using StatefulSets. It's designed specifically for audit logging workloads with features like hot/warm node architecture, automatic index lifecycle management, and comprehensive security (TLS and RBAC).

## Features

- **Kubernetes-Native**: Uses StatefulSets for stateful workloads
- **Single-Node and Multi-Node**: Supports both deployment patterns
- **Hot/Warm Architecture**: Separate node types for different data lifecycle stages
- **TLS/SSL**: Built-in TLS encryption for secure communication
- **RBAC**: Role-based access control enabled by default
- **Index Lifecycle Management**: Automatic index lifecycle policies
- **Audit Logging Optimized**: Designed for high-volume audit log ingestion
- **Persistence**: Configurable persistent storage
- **Resource Management**: CPU and memory requests/limits per node type
- **Health Checks**: Liveness and readiness probes
- **Cloud-Agnostic**: Works on any Kubernetes cluster (EKS, AKS, GKE, On-Prem)

## Usage

### Basic Single-Node Deployment

```hcl
module "opensearch" {
  source = "./modules/opensearch"

  name      = "opensearch"
  namespace = "logging"

  deployment_mode = "single"
  hot_nodes       = 1

  resources = {
    requests = {
      cpu    = "2"
      memory = "4Gi"
    }
    limits = {
      cpu    = "4"
      memory = "8Gi"
    }
  }

  persistence_enabled = true
  storage_size        = "100Gi"
  storage_class       = "fast-ssd"

  # Security
  tls_enabled = true
  rbac_enabled = true

  # ILM
  ilm_enabled  = true
  index_prefix = "audit-logs"
}
```

### Multi-Node Cluster with Hot/Warm Architecture

```hcl
module "opensearch" {
  source = "./modules/opensearch"

  name      = "opensearch-cluster"
  namespace = "logging"

  deployment_mode = "multi"

  # Master nodes
  master_nodes = 3

  # Hot nodes (for recent data)
  hot_nodes = 3

  # Warm nodes (for older data)
  warm_nodes = 2

  # Resource configuration
  master_resources = {
    requests = {
      cpu    = "1"
      memory = "2Gi"
    }
    limits = {
      cpu    = "2"
      memory = "4Gi"
    }
  }

  hot_node_resources = {
    requests = {
      cpu    = "4"
      memory = "8Gi"
    }
    limits = {
      cpu    = "8"
      memory = "16Gi"
    }
  }

  warm_node_resources = {
    requests = {
      cpu    = "2"
      memory = "4Gi"
    }
    limits = {
      cpu    = "4"
      memory = "8Gi"
    }
  }

  # Persistence
  persistence_enabled = true
  storage_size        = "500Gi"
  storage_class       = "fast-ssd"

  # Node placement
  hot_node_selector = {
    "node-type" = "hot"
  }

  warm_node_selector = {
    "node-type" = "warm"
  }

  # Security
  tls_enabled = true
  rbac_enabled = true

  # ILM with custom policies
  ilm_enabled  = true
  index_prefix = "audit-logs"

  ilm_policies = {
    audit-logs = {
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

  # Pod disruption budget
  pod_disruption_budget = {
    enabled         = true
    min_available   = 2
    max_unavailable = 0
  }
}
```

### High-Volume Audit Logging Configuration

```hcl
module "opensearch" {
  source = "./modules/opensearch"

  name      = "opensearch-audit"
  namespace = "audit"

  deployment_mode = "multi"
  master_nodes   = 3
  hot_nodes      = 6
  warm_nodes     = 4

  # High-resource configuration for hot nodes
  hot_node_resources = {
    requests = {
      cpu    = "8"
      memory = "32Gi"
    }
    limits = {
      cpu    = "16"
      memory = "64Gi"
    }
  }

  # Large persistent storage
  persistence_enabled = true
  storage_size        = "2Ti"
  storage_class       = "fast-ssd"

  # Security
  tls_enabled = true
  rbac_enabled = true

  # ILM for audit logs
  ilm_enabled  = true
  index_prefix = "audit-logs"

  # Custom ILM policy for audit logs
  ilm_policies = {
    audit-logs = {
      hot_phase = {
        min_age = "0s"
        rollover = {
          max_size = "100gb"
          max_age  = "1d"
          max_docs = 0
        }
      }
      warm_phase = {
        min_age = "1d"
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
        min_age = "365d"
      }
    }
  }

  # Node placement
  hot_node_selector = {
    "node-type" = "hot"
  }

  warm_node_selector = {
    "node-type" = "warm"
  }

  tolerations = [{
    key      = "audit"
    operator = "Equal"
    value    = "true"
    effect   = "NoSchedule"
  }]
}
```

## Requirements

- Terraform >= 1.6
- Kubernetes cluster (EKS, AKS, GKE, or On-Prem)
- Kubernetes provider configured
- Random provider (for password generation)
- Storage class for persistent volumes (if persistence is enabled)

## Inputs

### Core Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `name` | Name of the OpenSearch deployment | `string` | n/a | yes |
| `namespace` | Kubernetes namespace | `string` | `"default"` | no |
| `deployment_mode` | Deployment mode: 'single' or 'multi' | `string` | `"single"` | no |

### Cluster Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `master_nodes` | Number of dedicated master nodes | `number` | `0` | no |
| `hot_nodes` | Number of hot nodes | `number` | `1` | no |
| `warm_nodes` | Number of warm nodes | `number` | `0` | no |
| `data_nodes` | Number of data nodes | `number` | `0` | no |

### Image Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `opensearch_version` | OpenSearch version | `string` | `"2.11.0"` | no |
| `image_repository` | OpenSearch image repository | `string` | `"opensearchproject/opensearch"` | no |

### Resources

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `master_resources` | Resource requests and limits for master nodes | `object` | See variables.tf | no |
| `hot_node_resources` | Resource requests and limits for hot nodes | `object` | See variables.tf | no |
| `warm_node_resources` | Resource requests and limits for warm nodes | `object` | See variables.tf | no |

### Persistence

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `persistence_enabled` | Enable persistent storage | `bool` | `true` | no |
| `storage_class` | Storage class for persistent volumes | `string` | `""` | no |
| `storage_size` | Size of persistent volume per pod | `string` | `"100Gi"` | no |

### Security

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `tls_enabled` | Enable TLS/SSL | `bool` | `true` | no |
| `rbac_enabled` | Enable RBAC | `bool` | `true` | no |
| `admin_username` | Admin username | `string` | `"admin"` | no |
| `admin_password` | Admin password (auto-generated if not provided) | `string` | `""` | no |

### Index Lifecycle Management

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `ilm_enabled` | Enable Index Lifecycle Management | `bool` | `true` | no |
| `index_prefix` | Prefix for audit log indices | `string` | `"audit-logs"` | no |
| `ilm_policies` | ILM policies configuration | `map(object)` | See variables.tf | no |

## Outputs

| Name | Description |
|------|-------------|
| `name` | Name of the OpenSearch deployment |
| `namespace` | Kubernetes namespace |
| `cluster_name` | OpenSearch cluster name |
| `endpoint` | OpenSearch HTTP endpoint |
| `endpoint_url` | Full OpenSearch HTTP URL |
| `admin_username` | Admin username |
| `admin_password` | Admin password (sensitive) |
| `admin_secret_name` | Name of Kubernetes secret with admin credentials |
| `index_prefix` | Prefix for audit log indices |
| `tls_enabled` | Whether TLS is enabled |
| `rbac_enabled` | Whether RBAC is enabled |
| `ilm_enabled` | Whether ILM is enabled |
| `connection_info` | Connection information map |
| `deployment_summary` | Complete deployment summary |

## Connecting to OpenSearch

### Using the Endpoint

```bash
# Get endpoint from outputs
ENDPOINT=$(terraform output -raw endpoint_url)
USERNAME=$(terraform output -raw admin_username)
PASSWORD=$(terraform output -raw admin_password)

# Query OpenSearch
curl -u "${USERNAME}:${PASSWORD}" "${ENDPOINT}/_cluster/health"
```

### From Kubernetes Pods

```yaml
# Use the service name directly
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: app
    env:
    - name: OPENSEARCH_ENDPOINT
      value: "http://opensearch-http.logging.svc.cluster.local:9200"
```

### Using Credentials from Secret

```yaml
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: app
    env:
    - name: OPENSEARCH_USERNAME
      valueFrom:
        secretKeyRef:
          name: opensearch-admin-credentials
          key: username
    - name: OPENSEARCH_PASSWORD
      valueFrom:
        secretKeyRef:
          name: opensearch-admin-credentials
          key: password
```

## Hot/Warm Architecture

The hot/warm architecture separates nodes by data lifecycle:

- **Hot Nodes**: Handle recent, frequently accessed data
  - Higher CPU and memory resources
  - Faster storage (SSD)
  - Optimized for write and read performance

- **Warm Nodes**: Handle older, less frequently accessed data
  - Lower CPU and memory resources
  - Slower storage (HDD or cheaper SSD)
  - Optimized for read performance

- **Master Nodes**: Coordinate cluster operations
  - Dedicated master nodes for large clusters
  - No data storage (data: false)

## Index Lifecycle Management

ILM automatically manages indices through lifecycle stages:

1. **Hot Phase**: Active indices receiving writes
   - Rollover based on size, age, or document count
   - High performance storage

2. **Warm Phase**: Older indices, read-only
   - Reduce replicas
   - Force merge segments
   - Move to warm nodes

3. **Cold Phase**: Very old indices
   - Move to cold storage
   - Minimal resources

4. **Delete Phase**: Remove old indices
   - Based on retention policy

## Security

### TLS/SSL

TLS is enabled by default for secure communication:

```hcl
module "opensearch" {
  # ... other configuration ...

  tls_enabled = true
  # TLS certificates can be provided via secrets
  # or self-signed certificates will be generated
}
```

### RBAC

Role-based access control is enabled by default:

```hcl
module "opensearch" {
  # ... other configuration ...

  rbac_enabled = true
  admin_username = "admin"
  # Password is auto-generated and stored in Kubernetes secret
}
```

## Persistence

The module supports persistent storage using Kubernetes PersistentVolumes:

- **Storage Class**: Specify a storage class for dynamic provisioning
- **Storage Size**: Configure per-pod storage size
- **Access Mode**: Typically `ReadWriteOnce` for StatefulSets

## Monitoring

Enable monitoring for observability:

```hcl
module "opensearch" {
  # ... other configuration ...

  monitoring_enabled = true
}
```

## Architecture

The module creates the following Kubernetes resources:

1. **StatefulSets**: Separate StatefulSets for master, hot, and warm nodes
2. **Headless Service**: For StatefulSet pod discovery
3. **HTTP Service**: Exposes HTTP endpoint (port 9200)
4. **ConfigMap**: OpenSearch configuration
5. **ILM ConfigMap**: Index Lifecycle Management policies
6. **Secret**: Admin credentials (if enabled)
7. **Pod Disruption Budget**: Optional PDB for availability

## Design Decisions

- **StatefulSets**: Chosen for stateful, persistent workloads
- **Hot/Warm Architecture**: Optimized for audit logging workloads
- **TLS by Default**: Security-first approach
- **RBAC by Default**: Access control enabled
- **ILM Enabled**: Automatic index lifecycle management
- **Cloud-Agnostic**: Uses standard Kubernetes APIs
- **No Local Storage**: Assumes persistent volumes or managed services

## Notes

- StatefulSets require a headless service for pod discovery
- Each pod in a StatefulSet gets a stable network identity
- Persistent volumes are created per pod
- Admin password is auto-generated if not provided
- Credentials are stored in Kubernetes secrets, not in Terraform state
- ILM policies are configured via ConfigMaps
- For production, enable Pod Disruption Budgets
- Consider using dedicated nodes for hot/warm architecture

## License

This module is part of a portable, cloud-agnostic observability and audit platform.

