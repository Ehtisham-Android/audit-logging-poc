# On-Premise Terraform Entry Point

This directory contains the Terraform configuration for deploying a complete observability and audit platform on-premise using KVM/bare-metal infrastructure.

## Overview

This entry point deploys:

- **Kubernetes Cluster**: Bootstraped via kubeadm (optional) or use existing cluster
- **MinIO**: S3-compatible object storage for binary artifacts
- **OpenSearch**: Self-hosted search and analytics engine for audit logs
- **ClickHouse**: Self-hosted columnar database for analytics workloads

All components are deployed as Kubernetes-native workloads with no cloud dependencies.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    On-Premise Infrastructure                 │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌──────────────────────────────────────────────────────┐   │
│  │         Kubernetes Cluster (kubeadm)                 │   │
│  │  ┌──────────────┐  ┌──────────────┐                 │   │
│  │  │ Control Plane│  │ Worker Nodes│                 │   │
│  │  └──────────────┘  └──────────────┘                 │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐   │
│  │              Application Namespace                     │   │
│  │  ┌──────────────┐  ┌──────────────┐                 │   │
│  │  │  OpenSearch  │  │  ClickHouse   │                 │   │
│  │  │  (Stateful)  │  │  (Stateful)   │                 │   │
│  │  └──────────────┘  └──────────────┘                 │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐   │
│  │              MinIO Namespace                          │   │
│  │  ┌──────────────┐                                    │   │
│  │  │    MinIO     │  (S3-compatible object storage)   │   │
│  │  │  (Stateful)  │                                    │   │
│  │  └──────────────┘                                    │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

## Prerequisites

### For Kubernetes Bootstrap (Optional)

If using `bootstrap_kubernetes = true`:

1. **Control Plane Node Requirements**:
   - Linux (Ubuntu 20.04+, RHEL 8+, or similar)
   - 2+ CPU cores, 4GB+ RAM
   - Container runtime: containerd or Docker
   - kubeadm, kubelet, kubectl installed
   - Root or sudo access

2. **Network Requirements**:
   - Static IP address for control plane
   - Network connectivity between nodes
   - Ports: 6443 (API server), 10250 (kubelet), 2379-2380 (etcd), 10259-10260 (kube-scheduler, kube-controller-manager)

3. **Storage**:
   - Local storage for etcd and persistent volumes
   - Recommended: 50GB+ free space

### For Existing Kubernetes Cluster

1. **kubeconfig** file with cluster access
2. **kubectl** configured and working
3. **Storage Class** available (or use local-path-provisioner)

## Quick Start

### 1. Configure Variables

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your configuration
```

### 2. Initialize Terraform

```bash
terraform init
```

### 3. Plan Deployment

```bash
terraform plan
```

### 4. Apply Configuration

```bash
terraform apply
```

## Configuration Options

### Kubernetes Bootstrap

Set `bootstrap_kubernetes = true` to automatically bootstrap a Kubernetes cluster:

```hcl
bootstrap_kubernetes = true
kubernetes_version   = "v1.28.0"
control_plane_ip     = "192.168.1.100"
cri_socket           = "/var/run/containerd/containerd.sock"
```

**Note**: Bootstrap requires running Terraform from the control plane node with root/sudo access.

### Using Existing Cluster

If you already have a Kubernetes cluster:

```hcl
bootstrap_kubernetes = false
kubeconfig_path      = "~/.kube/config"
kubeconfig_context   = "my-cluster"
```

### Storage Configuration

The module automatically deploys `local-path-provisioner` for dynamic storage on bare-metal:

```hcl
create_storage_class         = true
storage_class_name           = "local-path"
local_path_provisioner_version = "0.0.24"
```

### MinIO Configuration

MinIO is deployed as a StatefulSet with persistent storage:

```hcl
minio_namespace   = "minio"
minio_replicas    = 1
minio_storage_size = "100Gi"
minio_service_type = "ClusterIP"  # Use NodePort for external access
```

**Access MinIO**:
- API: `minio.minio.svc.cluster.local:9000`
- Console: `minio-console.minio.svc.cluster.local:9001`
- Credentials: Stored in Kubernetes secret `minio-credentials`

### OpenSearch Configuration

Deploy OpenSearch in single or multi-node mode:

```hcl
opensearch_deployment_mode = "single"  # or "multi"
opensearch_hot_nodes       = 1
opensearch_warm_nodes      = 0
opensearch_storage_size    = "50Gi"
```

### ClickHouse Configuration

Deploy ClickHouse in single or cluster mode:

```hcl
clickhouse_deployment_mode = "single"  # or "cluster"
clickhouse_replicas       = 1
clickhouse_storage_size    = "100Gi"
```

## Accessing Services

After deployment, services are accessible within the cluster:

### OpenSearch

```bash
# Get endpoint
kubectl get svc -n observability opensearch-http

# Access from within cluster
curl http://opensearch-http.observability.svc.cluster.local:9200
```

### ClickHouse

```bash
# HTTP endpoint
curl http://clickhouse-http.observability.svc.cluster.local:8123

# Native TCP endpoint
clickhouse-client --host clickhouse-native.observability.svc.cluster.local --port 9000
```

### MinIO

```bash
# Get credentials
kubectl get secret minio-credentials -n minio -o jsonpath='{.data.root-user}' | base64 -d
kubectl get secret minio-credentials -n minio -o jsonpath='{.data.root-password}' | base64 -d

# Access API
curl http://minio-api.minio.svc.cluster.local:9000
```

## External Access

To expose services externally, change service types or use Ingress:

### NodePort Services

```hcl
minio_service_type = "NodePort"
```

### Ingress (Recommended)

Deploy an Ingress controller (e.g., NGINX Ingress) and create Ingress resources for each service.

## Storage Considerations

### Local Path Provisioner

The default storage class uses local-path-provisioner, which creates persistent volumes on the node's local filesystem. This is suitable for:

- Development and testing
- Single-node clusters
- Non-critical workloads

**Limitations**:
- No replication across nodes
- Data loss if node fails
- Not suitable for production multi-node clusters

### Production Storage

For production, consider:

1. **NFS**: Deploy NFS server and create NFS StorageClass
2. **Ceph**: Deploy Ceph cluster for distributed storage
3. **Longhorn**: Deploy Longhorn for replicated block storage
4. **External Storage**: Connect to existing SAN/NAS

Example NFS StorageClass:

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: nfs
provisioner: nfs-client
parameters:
  server: nfs-server.example.com
  path: /exports
```

Then set `storage_class_name = "nfs"` in your configuration.

## Security Considerations

### TLS/HTTPS

Enable TLS for production:

```hcl
opensearch_tls_enabled = true
```

### RBAC

RBAC is enabled by default for OpenSearch:

```hcl
opensearch_rbac_enabled = true
```

### Network Policies

Consider deploying Kubernetes NetworkPolicies to restrict traffic between namespaces.

### Secrets Management

All credentials are stored in Kubernetes secrets. For production, consider:

- External Secrets Operator
- HashiCorp Vault
- Sealed Secrets

## Troubleshooting

### Kubernetes Bootstrap Fails

1. Check kubeadm, kubelet, kubectl are installed
2. Verify container runtime is running
3. Check network connectivity
4. Review kubeadm logs: `journalctl -xeu kubelet`

### Pods Not Starting

1. Check node resources: `kubectl describe nodes`
2. Check storage class: `kubectl get storageclass`
3. Check persistent volume claims: `kubectl get pvc -A`
4. Check pod events: `kubectl describe pod <pod-name> -n <namespace>`

### Storage Issues

1. Verify storage class exists: `kubectl get storageclass`
2. Check PV creation: `kubectl get pv`
3. Review local-path-provisioner logs: `kubectl logs -n local-path-storage -l app=local-path-provisioner`

### Service Access Issues

1. Verify services exist: `kubectl get svc -A`
2. Check endpoints: `kubectl get endpoints -A`
3. Test from within cluster: `kubectl run -it --rm debug --image=busybox --restart=Never -- sh`

## Outputs

After deployment, view outputs:

```bash
terraform output
```

Key outputs:
- `minio_endpoint`: MinIO API endpoint
- `minio_root_user`: MinIO root user (sensitive)
- `minio_root_password`: MinIO root password (sensitive)
- `opensearch_http_endpoint`: OpenSearch HTTP endpoint
- `clickhouse_http_endpoint`: ClickHouse HTTP endpoint
- `object_storage_bucket_name`: Object storage bucket name

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning**: This will delete all data in persistent volumes. Backup data before destroying.

## Support

For issues or questions:
1. Check module READMEs in `../../modules/`
2. Review Kubernetes and component documentation
3. Check Terraform state: `terraform state list`

## Design Decisions

### Why kubeadm?

- Standard Kubernetes bootstrap tool
- Works on any Linux distribution
- No cloud dependencies
- Full control over cluster configuration

### Why MinIO?

- S3-compatible API
- Kubernetes-native deployment
- No external dependencies
- Suitable for on-premise environments

### Why Local Path Provisioner?

- Simple deployment
- No external storage required
- Suitable for development and single-node clusters
- Can be replaced with production storage solutions

### Why Self-Hosted OpenSearch/ClickHouse?

- Full control over configuration
- No cloud vendor lock-in
- Cost-effective for on-premise
- Kubernetes-native StatefulSets for stateful workloads

