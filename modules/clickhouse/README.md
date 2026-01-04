# ClickHouse Module

A Kubernetes-native Terraform module for deploying ClickHouse optimized for high-volume analytics workloads. Uses StatefulSets for stateful, persistent deployments with support for single-node and cluster modes.

## Overview

This module provides a cloud-agnostic ClickHouse deployment on Kubernetes using StatefulSets. It supports both single-node and cluster deployments with replication and sharding capabilities. The module is designed for production use with proper resource limits, persistence, health checks, and monitoring.

## Features

- **Kubernetes-Native**: Uses StatefulSets for stateful workloads
- **Single-Node and Cluster Mode**: Supports both deployment patterns
- **Replication and Sharding**: Configurable replication factor and shard count
- **High-Volume Optimized**: Tuned for analytics workloads
- **Persistence**: Configurable persistent storage
- **Resource Management**: CPU and memory requests/limits
- **Health Checks**: Liveness and readiness probes
- **Monitoring**: Optional Prometheus metrics endpoint
- **Cloud-Agnostic**: Works on any Kubernetes cluster (AWS EKS, Azure AKS, GKE, On-Prem)

## Usage

### Basic Single-Node Deployment

```hcl
module "clickhouse" {
  source = "./modules/clickhouse"

  name      = "clickhouse"
  namespace = "analytics"

  deployment_mode = "single"
  replicas        = 1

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

  http_port      = 8123
  native_tcp_port = 9000
}
```

### Cluster Mode with Replication

```hcl
module "clickhouse" {
  source = "./modules/clickhouse"

  name      = "clickhouse-cluster"
  namespace = "analytics"

  deployment_mode   = "cluster"
  shards            = 3
  replication_factor = 2

  resources = {
    requests = {
      cpu    = "4"
      memory = "8Gi"
    }
    limits = {
      cpu    = "8"
      memory = "16Gi"
    }
  }

  persistence_enabled = true
  storage_size        = "500Gi"
  storage_class       = "fast-ssd"

  # Remote servers configuration for cluster
  remote_servers_config = {
    cluster = {
      shard1 = {
        replicas = {
          replica1 = {
            host = "clickhouse-cluster-0.clickhouse-cluster-headless.analytics.svc.cluster.local"
            port = 9000
          }
          replica2 = {
            host = "clickhouse-cluster-1.clickhouse-cluster-headless.analytics.svc.cluster.local"
            port = 9000
          }
        }
      }
      shard2 = {
        replicas = {
          replica1 = {
            host = "clickhouse-cluster-2.clickhouse-cluster-headless.analytics.svc.cluster.local"
            port = 9000
          }
          replica2 = {
            host = "clickhouse-cluster-3.clickhouse-cluster-headless.analytics.svc.cluster.local"
            port = 9000
          }
        }
      }
      shard3 = {
        replicas = {
          replica1 = {
            host = "clickhouse-cluster-4.clickhouse-cluster-headless.analytics.svc.cluster.local"
            port = 9000
          }
          replica2 = {
            host = "clickhouse-cluster-5.clickhouse-cluster-headless.analytics.svc.cluster.local"
            port = 9000
          }
        }
      }
    }
  }

  metrics_enabled = true
  metrics_port     = 9363

  pod_disruption_budget = {
    enabled         = true
    min_available   = 2
    max_unavailable = 0
  }
}
```

### High-Volume Analytics Configuration

```hcl
module "clickhouse" {
  source = "./modules/clickhouse"

  name      = "clickhouse-analytics"
  namespace = "analytics"

  deployment_mode   = "cluster"
  shards            = 6
  replication_factor = 2

  # High-resource configuration
  resources = {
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
  storage_access_mode = "ReadWriteOnce"

  # Node placement
  node_selector = {
    "node-type" = "analytics"
  }

  tolerations = [{
    key      = "analytics"
    operator = "Equal"
    value    = "true"
    effect   = "NoSchedule"
  }]

  # Health checks
  liveness_probe = {
    enabled          = true
    initial_delay    = 60
    period_seconds   = 30
    timeout_seconds  = 10
    failure_threshold = 3
  }

  readiness_probe = {
    enabled          = true
    initial_delay    = 30
    period_seconds   = 10
    timeout_seconds  = 5
    failure_threshold = 3
  }

  metrics_enabled = true
}
```

## Requirements

- Terraform >= 1.6
- Kubernetes cluster (EKS, AKS, GKE, or On-Prem)
- Kubernetes provider configured
- Storage class for persistent volumes (if persistence is enabled)

## Inputs

### Core Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `name` | Name of the ClickHouse deployment | `string` | n/a | yes |
| `namespace` | Kubernetes namespace | `string` | `"default"` | no |
| `deployment_mode` | Deployment mode: 'single' or 'cluster' | `string` | `"single"` | no |

### Cluster Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `replicas` | Number of ClickHouse replicas | `number` | `1` | no |
| `shards` | Number of shards (for cluster mode) | `number` | `1` | no |
| `replication_factor` | Replication factor for distributed tables | `number` | `1` | no |

### Image Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `clickhouse_version` | ClickHouse version | `string` | `"23.12"` | no |
| `image_repository` | ClickHouse image repository | `string` | `"clickhouse/clickhouse-server"` | no |
| `image_pull_policy` | Image pull policy | `string` | `"IfNotPresent"` | no |

### Resources

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `resources` | Resource requests and limits | `object` | See variables.tf | no |

### Persistence

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `persistence_enabled` | Enable persistent storage | `bool` | `true` | no |
| `storage_class` | Storage class for persistent volumes | `string` | `""` | no |
| `storage_size` | Size of persistent volume per pod | `string` | `"100Gi"` | no |
| `storage_access_mode` | Access mode for persistent volumes | `string` | `"ReadWriteOnce"` | no |

### Network

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `http_port` | HTTP port for ClickHouse | `number` | `8123` | no |
| `native_tcp_port` | Native TCP port for ClickHouse | `number` | `9000` | no |
| `interserver_http_port` | Interserver HTTP port for replication | `number` | `9009` | no |
| `service_type` | Kubernetes service type | `string` | `"ClusterIP"` | no |

### Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `clickhouse_config` | Additional ClickHouse configuration | `map(any)` | `{}` | no |
| `users_config` | ClickHouse users configuration | `map(any)` | See variables.tf | no |
| `remote_servers_config` | Remote servers configuration for cluster mode | `map(any)` | `{}` | no |

### Monitoring

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `metrics_enabled` | Enable Prometheus metrics endpoint | `bool` | `true` | no |
| `metrics_port` | Port for Prometheus metrics | `number` | `9363` | no |

## Outputs

| Name | Description |
|------|-------------|
| `name` | Name of the ClickHouse deployment |
| `namespace` | Kubernetes namespace |
| `http_endpoint` | HTTP endpoint for ClickHouse |
| `http_url` | Full HTTP URL |
| `native_tcp_endpoint` | Native TCP endpoint for ClickHouse |
| `connection_info` | Connection information map |
| `statefulset_name` | Name of the StatefulSet |
| `statefulset_replicas` | Number of StatefulSet replicas |
| `deployment_summary` | Complete deployment summary |

## Connecting to ClickHouse

### HTTP Endpoint

```bash
# Using the HTTP endpoint
curl http://clickhouse-http.default.svc.cluster.local:8123

# Query example
curl 'http://clickhouse-http.default.svc.cluster.local:8123/?query=SELECT%201'
```

### Native TCP Endpoint

```bash
# Using clickhouse-client
clickhouse-client --host clickhouse-native.default.svc.cluster.local --port 9000
```

### From Kubernetes Pods

```yaml
# Use the service name directly
http://clickhouse-http.analytics.svc.cluster.local:8123
```

## Architecture

The module creates the following Kubernetes resources:

1. **StatefulSet**: Main ClickHouse deployment with persistent storage
2. **Headless Service**: For StatefulSet pod discovery
3. **HTTP Service**: Exposes HTTP endpoint (port 8123)
4. **Native TCP Service**: Exposes native TCP endpoint (port 9000)
5. **ConfigMap**: ClickHouse configuration files
6. **Pod Disruption Budget**: Optional PDB for availability

## StatefulSet Benefits

- **Stable Network Identity**: Each pod gets a stable hostname
- **Ordered Deployment**: Pods are created and scaled in order
- **Persistent Storage**: Each pod gets its own persistent volume
- **Ordered Scaling**: Pods are scaled down in reverse order
- **Ordered Updates**: Pods are updated in order

## High-Volume Analytics Optimization

For high-volume analytics workloads, consider:

1. **Resource Allocation**: Allocate sufficient CPU and memory
2. **Storage**: Use fast storage (SSD) with appropriate size
3. **Sharding**: Distribute data across multiple shards
4. **Replication**: Use replication for high availability
5. **Node Placement**: Use node selectors and tolerations for dedicated nodes
6. **Monitoring**: Enable metrics for observability

## Persistence

The module supports persistent storage using Kubernetes PersistentVolumes:

- **Storage Class**: Specify a storage class for dynamic provisioning
- **Storage Size**: Configure per-pod storage size
- **Access Mode**: Typically `ReadWriteOnce` for StatefulSets

## Monitoring

Enable Prometheus metrics:

```hcl
module "clickhouse" {
  # ... other configuration ...

  metrics_enabled = true
  metrics_port     = 9363
}
```

Metrics are available at: `http://<service>:9363/metrics`

## Security

The module includes:

- **Security Context**: Runs as non-root user
- **Network Policies**: Can be combined with Kubernetes NetworkPolicies
- **User Configuration**: Configurable user authentication

## Backup

For backup configuration, use external backup tools or CronJobs:

```hcl
resource "kubernetes_cron_job" "clickhouse_backup" {
  metadata {
    name      = "clickhouse-backup"
    namespace = "analytics"
  }

  spec {
    schedule = "0 2 * * *"
    job_template {
      spec {
        template {
          spec {
            container {
              name  = "backup"
              image = "clickhouse/clickhouse-server:23.12"
              command = [
                "clickhouse-client",
                "--query", "BACKUP DATABASE default TO Disk('backups', 'backup-$(date +%Y%m%d)')"
              ]
            }
          }
        }
      }
    }
  }
}
```

## Design Decisions

- **StatefulSets**: Chosen for stateful, persistent workloads
- **Cloud-Agnostic**: Uses standard Kubernetes APIs
- **ConfigMaps**: Configuration managed via ConfigMaps
- **Health Checks**: Liveness and readiness probes for reliability
- **Resource Limits**: Enforced to prevent resource exhaustion
- **Persistence**: Optional but recommended for production

## Notes

- StatefulSets require a headless service for pod discovery
- Each pod in a StatefulSet gets a stable network identity
- Persistent volumes are created per pod
- Cluster mode requires proper remote_servers configuration
- For production, enable Pod Disruption Budgets
- Consider using dedicated nodes for high-volume workloads

## License

This module is part of a portable, cloud-agnostic observability and audit platform.

