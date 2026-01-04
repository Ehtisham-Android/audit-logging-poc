# Observability Module

A Kubernetes-native Terraform module for deploying a complete observability stack including Prometheus (metrics), Grafana (dashboards), and logging agents. Integrates seamlessly with OpenSearch and ClickHouse.

## Overview

This module provides a production-ready observability stack on Kubernetes with:
- **Prometheus**: Metrics collection and storage
- **Grafana**: Visualization and dashboards
- **Logging**: Platform logging collection (Fluent Bit)
- **Integration**: Native integration with OpenSearch (logs) and ClickHouse (metrics)

## Features

- **Kubernetes-Native**: Uses StatefulSets, Deployments, and DaemonSets
- **Prometheus**: Metrics collection with persistent storage
- **Grafana**: Dashboards with pre-configured datasources
- **Logging**: Fluent Bit for log collection and forwarding
- **OpenSearch Integration**: Automatic log forwarding to OpenSearch
- **ClickHouse Integration**: Metrics export to ClickHouse
- **Secure Access**: TLS support and authentication
- **Ingress Support**: External access via ingress
- **Cloud-Agnostic**: Works on any Kubernetes cluster

## Usage

### Basic Observability Stack

```hcl
module "observability" {
  source = "./modules/observability"

  name      = "observability"
  namespace = "observability"

  # Enable all components
  prometheus_enabled = true
  grafana_enabled   = true
  logging_enabled   = true

  # Resource configuration
  prometheus_resources = {
    requests = {
      cpu    = "2"
      memory = "4Gi"
    }
    limits = {
      cpu    = "4"
      memory = "8Gi"
    }
  }

  grafana_resources = {
    requests = {
      cpu    = "500m"
      memory = "512Mi"
    }
    limits = {
      cpu    = "2"
      memory = "2Gi"
    }
  }

  # Storage
  prometheus_storage_size = "50Gi"
  grafana_storage_size    = "10Gi"
}
```

### With OpenSearch and ClickHouse Integration

```hcl
# OpenSearch module
module "opensearch" {
  source = "./modules/opensearch"
  # ... configuration ...
}

# ClickHouse module
module "clickhouse" {
  source = "./modules/clickhouse"
  # ... configuration ...
}

# Observability with integrations
module "observability" {
  source = "./modules/observability"

  name      = "observability"
  namespace = "observability"

  # Prometheus configuration
  prometheus_enabled     = true
  prometheus_retention   = "30d"
  prometheus_storage_size = "100Gi"

  # Grafana configuration
  grafana_enabled = true
  grafana_admin_username = "admin"

  # Logging configuration
  logging_enabled = true
  logging_type    = "fluent-bit"

  # OpenSearch integration
  opensearch_endpoint    = module.opensearch.endpoint
  opensearch_username   = module.opensearch.admin_username
  opensearch_password   = module.opensearch.admin_password
  opensearch_index_prefix = "platform-logs"
  opensearch_tls_enabled = module.opensearch.tls_enabled

  # ClickHouse integration
  clickhouse_endpoint = module.clickhouse.http_endpoint
  clickhouse_database = "metrics"
  clickhouse_table    = "prometheus_metrics"

  # Security
  tls_enabled = true
  auth_enabled = true

  # Ingress for external access
  ingress_enabled = true
  ingress_host    = "grafana.example.com"
  ingress_class   = "nginx"
  ingress_annotations = {
    "cert-manager.io/cluster-issuer" = "letsencrypt-prod"
  }
}
```

### Production Configuration

```hcl
module "observability" {
  source = "./modules/observability"

  name      = "observability"
  namespace = "observability"

  # Prometheus - high retention
  prometheus_enabled     = true
  prometheus_retention   = "90d"
  prometheus_storage_size = "500Gi"
  prometheus_resources = {
    requests = {
      cpu    = "4"
      memory = "8Gi"
    }
    limits = {
      cpu    = "8"
      memory = "16Gi"
    }
  }

  # Grafana - persistent dashboards
  grafana_enabled = true
  grafana_storage_size = "20Gi"
  grafana_resources = {
    requests = {
      cpu    = "1"
      memory = "1Gi"
    }
    limits = {
      cpu    = "4"
      memory = "4Gi"
    }
  }

  # Logging - high volume
  logging_enabled = true
  logging_type    = "fluent-bit"
  logging_resources = {
    requests = {
      cpu    = "200m"
      memory = "256Mi"
    }
    limits = {
      cpu    = "1"
      memory = "1Gi"
    }
  }

  # Integrations
  opensearch_endpoint    = "opensearch-http.logging.svc.cluster.local:9200"
  opensearch_username   = "admin"
  opensearch_password   = var.opensearch_password
  opensearch_index_prefix = "platform-logs"

  clickhouse_endpoint = "clickhouse-http.analytics.svc.cluster.local:8123"
  clickhouse_database = "metrics"

  # Security
  tls_enabled = true
  auth_enabled = true

  # External access
  ingress_enabled = true
  ingress_host    = "monitoring.example.com"
  ingress_class   = "nginx"

  # Node placement
  node_selector = {
    "node-type" = "monitoring"
  }

  tolerations = [{
    key      = "monitoring"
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
- Storage classes for persistent volumes
- OpenSearch module (optional, for log integration)
- ClickHouse module (optional, for metrics integration)

## Inputs

### Core Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `name` | Name of the observability deployment | `string` | `"observability"` | no |
| `namespace` | Kubernetes namespace | `string` | `"observability"` | no |

### Prometheus Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `prometheus_enabled` | Enable Prometheus | `bool` | `true` | no |
| `prometheus_version` | Prometheus version | `string` | `"v2.48.0"` | no |
| `prometheus_retention` | Data retention period | `string` | `"30d"` | no |
| `prometheus_storage_size` | Storage size for Prometheus | `string` | `"50Gi"` | no |
| `prometheus_resources` | Resource requests and limits | `object` | See variables.tf | no |

### Grafana Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `grafana_enabled` | Enable Grafana | `bool` | `true` | no |
| `grafana_version` | Grafana version | `string` | `"10.2.0"` | no |
| `grafana_admin_username` | Admin username | `string` | `"admin"` | no |
| `grafana_admin_password` | Admin password (auto-generated if not provided) | `string` | `""` | no |
| `grafana_storage_size` | Storage size for Grafana | `string` | `"10Gi"` | no |
| `grafana_resources` | Resource requests and limits | `object` | See variables.tf | no |

### Logging Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `logging_enabled` | Enable logging collection | `bool` | `true` | no |
| `logging_type` | Logging agent type | `string` | `"fluent-bit"` | no |
| `logging_resources` | Resource requests and limits | `object` | See variables.tf | no |

### Integration Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `opensearch_endpoint` | OpenSearch endpoint URL | `string` | `""` | no |
| `opensearch_username` | OpenSearch username | `string` | `"admin"` | no |
| `opensearch_password` | OpenSearch password | `string` | `""` | no |
| `opensearch_index_prefix` | Index prefix for logs | `string` | `"platform-logs"` | no |
| `clickhouse_endpoint` | ClickHouse HTTP endpoint | `string` | `""` | no |
| `clickhouse_database` | ClickHouse database name | `string` | `"metrics"` | no |

### Security Configuration

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `tls_enabled` | Enable TLS | `bool` | `true` | no |
| `auth_enabled` | Enable authentication | `bool` | `true` | no |
| `ingress_enabled` | Enable ingress | `bool` | `false` | no |
| `ingress_host` | Ingress hostname | `string` | `""` | no |

## Outputs

| Name | Description |
|------|-------------|
| `prometheus_endpoint` | Prometheus endpoint URL |
| `prometheus_url` | Full Prometheus URL |
| `grafana_endpoint` | Grafana endpoint URL |
| `grafana_url` | Full Grafana URL |
| `grafana_ingress_url` | Grafana ingress URL (if enabled) |
| `grafana_admin_username` | Grafana admin username |
| `grafana_admin_password` | Grafana admin password (sensitive) |
| `opensearch_integration` | OpenSearch integration information |
| `clickhouse_integration` | ClickHouse integration information |
| `connection_info` | Connection information map |
| `deployment_summary` | Complete deployment summary |

## Accessing Dashboards

### Internal Access (ClusterIP)

```bash
# Port forward to Grafana
kubectl port-forward -n observability svc/observability-grafana 3000:3000

# Access at http://localhost:3000
# Username: admin
# Password: (from terraform output)
```

### External Access (Ingress)

```hcl
module "observability" {
  # ... other configuration ...

  ingress_enabled = true
  ingress_host    = "monitoring.example.com"
  ingress_class   = "nginx"
}
```

Access at: `https://monitoring.example.com`

## Integration with OpenSearch

The module automatically configures Fluent Bit to forward logs to OpenSearch:

```hcl
module "observability" {
  # ... other configuration ...

  opensearch_endpoint    = module.opensearch.endpoint
  opensearch_username   = module.opensearch.admin_username
  opensearch_password   = module.opensearch.admin_password
  opensearch_index_prefix = "platform-logs"
  opensearch_tls_enabled = module.opensearch.tls_enabled
}
```

Logs are automatically indexed in OpenSearch with the prefix `platform-logs-*`.

## Integration with ClickHouse

Prometheus metrics can be exported to ClickHouse for long-term storage and analytics:

```hcl
module "observability" {
  # ... other configuration ...

  clickhouse_endpoint = module.clickhouse.http_endpoint
  clickhouse_database = "metrics"
  clickhouse_table    = "prometheus_metrics"
}
```

Grafana is pre-configured with a ClickHouse datasource for querying metrics.

## Grafana Dashboards

### Pre-configured Datasources

The module automatically configures Grafana with:
- **Prometheus**: Default datasource for metrics
- **OpenSearch**: For log queries (if endpoint provided)
- **ClickHouse**: For analytics queries (if endpoint provided)

### Adding Custom Dashboards

```hcl
module "observability" {
  # ... other configuration ...

  grafana_dashboards = [
    {
      name    = "platform-overview"
      content = file("${path.module}/dashboards/platform-overview.json")
    }
  ]
}
```

## Prometheus Scrape Configuration

### Default Scrape Targets

Prometheus automatically scrapes:
- Prometheus itself
- Kubernetes API server
- Kubernetes nodes
- Kubernetes pods (with annotations)

### Custom Scrape Configs

```hcl
module "observability" {
  # ... other configuration ...

  additional_scrape_configs = [
    {
      job_name = "custom-app"
      static_configs = [{
        targets = ["custom-app:8080"]
      }]
    }
  ]
}
```

## Security Best Practices

### TLS/SSL

```hcl
module "observability" {
  # ... other configuration ...

  tls_enabled = true
  tls_certificate_secret = "grafana-tls-cert"
  tls_key_secret         = "grafana-tls-key"
}
```

### Authentication

```hcl
module "observability" {
  # ... other configuration ...

  auth_enabled = true
  grafana_admin_username = "admin"
  # Password is auto-generated and stored in Kubernetes secret
}
```

### Ingress Security

```hcl
module "observability" {
  # ... other configuration ...

  ingress_enabled = true
  ingress_host    = "monitoring.example.com"
  ingress_annotations = {
    "cert-manager.io/cluster-issuer" = "letsencrypt-prod"
    "nginx.ingress.kubernetes.io/ssl-redirect" = "true"
    "nginx.ingress.kubernetes.io/force-ssl-redirect" = "true"
  }
}
```

## Architecture

The module creates the following Kubernetes resources:

1. **Prometheus StatefulSet**: Metrics collection with persistent storage
2. **Grafana Deployment**: Dashboard visualization with persistent storage
3. **Fluent Bit DaemonSet**: Log collection agent on each node
4. **Services**: ClusterIP services for internal access
5. **Ingress**: Optional ingress for external access
6. **ConfigMaps**: Configuration for Prometheus, Grafana, and Fluent Bit
7. **Secrets**: Credentials for Grafana and integrations
8. **Service Accounts**: For Prometheus and Fluent Bit

## Design Decisions

- **Kubernetes-Native**: Uses standard Kubernetes resources
- **StatefulSets for Prometheus**: Persistent metrics storage
- **Deployments for Grafana**: Stateless with persistent config
- **DaemonSets for Logging**: One agent per node
- **Cloud-Agnostic**: Works on any Kubernetes cluster
- **Integration-First**: Native support for OpenSearch and ClickHouse
- **Security-First**: TLS and authentication enabled by default

## Notes

- Prometheus uses StatefulSets for persistent storage
- Grafana uses Deployments with PVCs for dashboard persistence
- Fluent Bit runs as a DaemonSet to collect logs from all nodes
- Admin passwords are auto-generated and stored in Kubernetes secrets
- Grafana datasources are automatically configured based on provided endpoints
- Logs are forwarded to OpenSearch with automatic indexing
- Metrics can be exported to ClickHouse for long-term analytics

## License

This module is part of a portable, cloud-agnostic observability and audit platform.

