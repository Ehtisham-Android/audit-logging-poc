# OpenSearch Log POC - Terraform Infrastructure

A **production-grade, cloud-agnostic** Terraform codebase for deploying an observability and audit platform. Designed to work equally well on **AWS, Azure, and On-Premise** infrastructure.

## Overview

This project provides modular Terraform infrastructure for:

- **Kubernetes** - Cloud-agnostic cluster management (supports managed and self-hosted)
- **OpenSearch** - Self-hosted search and analytics engine for audit logs
- **ClickHouse** - Self-hosted columnar database for analytics workloads
- **Object Storage** - S3-compatible storage (AWS S3, Azure Blob, MinIO)
- **Observability** - Prometheus, Grafana, and logging stack
- **Network** - Cloud-agnostic VPC/VNet infrastructure

## Architecture Principles

### Cloud-Agnostic Design
- **No provider lock-in**: All modules use abstracted interfaces
- **Provider-specific resources injected via variables**: Modules accept provider-agnostic configuration
- **Composable modules**: Each module can be used independently or composed together

### Production-Grade Standards
- **Security-first**: TLS, encryption at rest/in-transit, RBAC enabled by default
- **Validation**: Input validation on all critical variables
- **Consistent interfaces**: Standardized variable naming and output structure
- **No hard-coded values**: All configuration via variables with sensible defaults

### Module Design
- **Single responsibility**: Each module has one clear purpose
- **Clean boundaries**: No cross-module internal references
- **Reusable**: Modules can be used independently or composed
- **Well-documented**: Comprehensive READMEs with examples

## Project Structure

```
.
├── modules/              # Reusable Terraform modules
│   ├── clickhouse/      # ClickHouse deployment (Kubernetes-native)
│   ├── kubernetes/      # Kubernetes cluster abstraction
│   ├── network/         # Network infrastructure (VPC/VNet)
│   ├── object-storage/  # Object storage (S3-compatible)
│   ├── observability/   # Prometheus, Grafana, logging
│   └── opensearch/      # OpenSearch deployment (Kubernetes-native)
├── environments/        # Environment-specific configurations
│   └── onprem/          # On-premise deployment (kubeadm, MinIO)
└── README.md           # This file
```

## Quick Start

### Prerequisites

- Terraform >= 1.6
- Kubernetes cluster (or use on-premise bootstrap)
- kubectl configured (for Kubernetes-native modules)

### Using Modules

Each module is designed to be used independently:

```hcl
module "opensearch" {
  source = "./modules/opensearch"

  name      = "opensearch"
  namespace = "observability"

  deployment_mode = "single"
  hot_nodes       = 1
  storage_size    = "50Gi"
}
```

### On-Premise Deployment

See [environments/onprem/README.md](environments/onprem/README.md) for complete on-premise deployment instructions.

## Module Standards

### Variable Naming

- **Resource names**: `name` (not `name_prefix` or `cluster_name`)
- **Storage**: `storage_class_name` (consistent across modules)
- **Versions**: `*_version` (e.g., `opensearch_version`, `clickhouse_version`)
- **Images**: `image_repository` (consistent)
- **Feature flags**: `*_enabled` suffix pattern
- **Namespaces**: `namespace` (not `ns`)

### Output Structure

All modules provide:
- `name` - Resource name
- `namespace` - Kubernetes namespace (if applicable)
- `connection_info` - Connection details for the service
- `deployment_summary` - Complete deployment configuration summary

### Validation

Critical variables include validation:
- CIDR blocks validated for format
- Port numbers validated for ranges
- Enum values validated against allowed options
- Resource limits validated for reasonable bounds

## Module Documentation

Each module includes comprehensive documentation:

- **README.md** - Usage examples, configuration options, design decisions
- **variables.tf** - All inputs with descriptions and defaults
- **outputs.tf** - All outputs with descriptions
- **main.tf** - Implementation with comments for key decisions

## Design Decisions

### Why Cloud-Agnostic?

This platform is designed for organizations that:
- Need to avoid vendor lock-in
- Operate in multi-cloud environments
- Have on-premise requirements
- Need consistent infrastructure across environments

### Why Kubernetes-Native?

- **Portability**: Works on any Kubernetes distribution
- **Standard APIs**: Uses standard Kubernetes resources
- **No cloud dependencies**: StatefulSets, Services, ConfigMaps
- **Production-ready**: Supports persistence, scaling, health checks

### Why Modular?

- **Reusability**: Use modules independently or together
- **Composability**: Mix and match modules as needed
- **Maintainability**: Clear boundaries and responsibilities
- **Testability**: Test modules in isolation

## Security Considerations

### Default Security Posture

- **TLS/HTTPS**: Enabled by default where applicable
- **Encryption**: At rest and in transit enabled
- **RBAC**: Enabled for OpenSearch and Kubernetes
- **Secrets**: Stored in Kubernetes secrets, never in code
- **Network Policies**: Supported (deploy separately)

### Production Hardening

For production deployments:
1. Enable TLS for all services
2. Use external secrets management (Vault, External Secrets Operator)
3. Deploy network policies
4. Enable audit logging
5. Use dedicated service accounts with least privilege
6. Regular security updates and patching

## Contributing

### Code Standards

- Follow existing variable naming conventions
- Add validation to critical variables
- Include comprehensive descriptions
- Update READMEs with examples
- Ensure modules are composable
- Avoid provider-specific assumptions

### Testing

- Test modules independently
- Test module composition
- Validate on multiple Kubernetes distributions
- Test with different storage backends

## Anti-Patterns to Avoid

❌ **Don't hard-code values**: Use variables with defaults
❌ **Don't assume provider-specific features**: Abstract via variables
❌ **Don't create tight coupling**: Use outputs and inputs
❌ **Don't skip validation**: Validate critical inputs
❌ **Don't store secrets in code**: Use Kubernetes secrets or external systems

## Support

For module-specific questions, see individual module READMEs:
- [OpenSearch Module](modules/opensearch/README.md)
- [ClickHouse Module](modules/clickhouse/README.md)
- [Kubernetes Module](modules/kubernetes/README.md)
- [Network Module](modules/network/README.md)
- [Object Storage Module](modules/object-storage/README.md)
- [Observability Module](modules/observability/README.md)

## License

[Add your license here]

