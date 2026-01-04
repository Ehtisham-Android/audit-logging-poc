# On-Premise Terraform Entry Point
# Deploys Kubernetes via kubeadm, MinIO for object storage, and self-hosted OpenSearch/ClickHouse
# Designed for KVM/bare-metal environments with no cloud dependencies

terraform {
  required_version = ">= 1.6"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.11"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}

# Local values
locals {
  cluster_name = var.cluster_name
  namespace    = var.namespace

  # Kubernetes networking defaults
  service_cidr = var.service_cidr
  pod_cidr     = var.pod_cidr

  # MinIO configuration
  minio_namespace = var.minio_namespace
  minio_endpoint  = "minio.${local.minio_namespace}.svc.cluster.local:9000"

  # Common labels
  common_labels = merge(
    var.labels,
    {
      environment = "onprem"
      managed-by  = "terraform"
    }
  )
}

# Kubernetes provider configuration
# Assumes kubeconfig is available after kubeadm bootstrap
provider "kubernetes" {
  config_path    = var.kubeconfig_path != "" ? var.kubeconfig_path : "~/.kube/config"
  config_context = var.kubeconfig_context != "" ? var.kubeconfig_context : null
}

provider "helm" {
  kubernetes {
    config_path    = var.kubeconfig_path != "" ? var.kubeconfig_path : "~/.kube/config"
    config_context = var.kubeconfig_context != "" ? var.kubeconfig_context : null
  }
}

# ============================================================================
# Kubernetes Cluster Bootstrap (kubeadm-compatible)
# ============================================================================

# Generate kubeadm init configuration
resource "local_file" "kubeadm_config" {
  count = var.bootstrap_kubernetes ? 1 : 0

  filename = "${path.module}/kubeadm-config.yaml"
  content = yamlencode({
    apiVersion = "kubeadm.k8s.io/v1beta3"
    kind       = "InitConfiguration"
    localAPIEndpoint = {
      advertiseAddress = var.control_plane_ip
      bindPort         = 6443
    }
    nodeRegistration = {
      criSocket = var.cri_socket
    }
    clusterConfiguration = {
      apiVersion        = "kubeadm.k8s.io/v1beta3"
      kind              = "ClusterConfiguration"
      kubernetesVersion  = var.kubernetes_version
      controlPlaneEndpoint = "${var.control_plane_ip}:6443"
      networking = {
        serviceSubnet = local.service_cidr
        podSubnet     = local.pod_cidr
      }
      etcd = {
        local = {
          dataDir = "/var/lib/etcd"
        }
      }
      apiServer = {
        extraArgs = {
          "service-node-port-range" = "30000-32767"
        }
      }
    }
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Bootstrap script for kubeadm initialization
resource "local_file" "bootstrap_script" {
  count = var.bootstrap_kubernetes ? 1 : 0

  filename = "${path.module}/bootstrap-k8s.sh"
  content = <<-EOT
#!/bin/bash
set -euo pipefail

# Install prerequisites
if ! command -v kubeadm &> /dev/null; then
  echo "kubeadm not found. Please install Kubernetes tools first."
  exit 1
fi

# Initialize cluster with kubeadm
kubeadm init \
  --config=${local_file.kubeadm_config[0].filename} \
  --upload-certs \
  --skip-phases=addon/kube-proxy

# Setup kubeconfig for root user
mkdir -p $HOME/.kube
cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
chown $(id -u):$(id -g) $HOME/.kube/config

# Install CNI plugin (Calico)
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v${var.calico_version}/manifests/tigera-operator.yaml
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v${var.calico_version}/manifests/custom-resources.yaml

# Wait for nodes to be ready
kubectl wait --for=condition=Ready nodes --all --timeout=300s

echo "Kubernetes cluster initialized successfully"
EOT

  file_permission = "0755"
}

# Execute bootstrap (if enabled)
resource "null_resource" "bootstrap_kubernetes" {
  count = var.bootstrap_kubernetes ? 1 : 0

  triggers = {
    kubeadm_config = local_file.kubeadm_config[0].content
    kubernetes_version = var.kubernetes_version
  }

  provisioner "local-exec" {
    command     = local_file.bootstrap_script[0].filename
    interpreter = ["bash", "-c"]
    on_failure  = fail
  }

  depends_on = [
    local_file.kubeadm_config,
    local_file.bootstrap_script
  ]
}

# ============================================================================
# Storage Class (Local Path Provisioner for bare-metal)
# ============================================================================

# Deploy local-path-provisioner for dynamic storage
resource "kubernetes_namespace" "local_storage" {
  count = var.create_storage_class ? 1 : 0

  metadata {
    name   = "local-path-storage"
    labels = local.common_labels
  }
}

resource "helm_release" "local_path_provisioner" {
  count = var.create_storage_class ? 1 : 0

  name       = "local-path-provisioner"
  repository = "https://charts.rancher.io"
  chart      = "local-path-provisioner"
  namespace  = kubernetes_namespace.local_storage[0].metadata[0].name
  version    = var.local_path_provisioner_version

  set {
    name  = "storageClass.defaultClass"
    value = "true"
  }

  set {
    name  = "storageClass.name"
    value = var.storage_class_name
  }

  depends_on = [
    kubernetes_namespace.local_storage
  ]
}

# ============================================================================
# MinIO Object Storage
# ============================================================================

# MinIO namespace
resource "kubernetes_namespace" "minio" {
  metadata {
    name   = local.minio_namespace
    labels = merge(local.common_labels, { component = "object-storage" })
  }
}

# Generate MinIO root credentials
resource "random_password" "minio_root_password" {
  length  = 32
  special = true
}

resource "random_password" "minio_root_user" {
  length  = 16
  special = false
  upper   = false
}

# MinIO credentials secret
resource "kubernetes_secret" "minio_credentials" {
  metadata {
    name      = "minio-credentials"
    namespace = kubernetes_namespace.minio.metadata[0].name
    labels    = merge(local.common_labels, { component = "object-storage" })
  }

  data = {
    root-user     = random_password.minio_root_user.result
    root-password = random_password.minio_root_password.result
  }

  type = "Opaque"
}

# MinIO StatefulSet
resource "kubernetes_stateful_set" "minio" {
  metadata {
    name      = "minio"
    namespace = kubernetes_namespace.minio.metadata[0].name
    labels    = merge(local.common_labels, { component = "object-storage", app = "minio" })
  }

  spec {
    service_name = "minio"
    replicas     = var.minio_replicas

    selector {
      match_labels = {
        app = "minio"
      }
    }

    template {
      metadata {
        labels = {
          app = "minio"
        }
      }

      spec {
        container {
          name  = "minio"
          image = "${var.minio_image}:${var.minio_version}"

          args = [
            "server",
            "/data",
            "--console-address",
            ":9001"
          ]

          env {
            name = "MINIO_ROOT_USER"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.minio_credentials.metadata[0].name
                key  = "root-user"
              }
            }
          }

          env {
            name = "MINIO_ROOT_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.minio_credentials.metadata[0].name
                key  = "root-password"
              }
            }
          }

          ports {
            name           = "api"
            container_port = 9000
            protocol       = "TCP"
          }

          ports {
            name           = "console"
            container_port = 9001
            protocol       = "TCP"
          }

          resources {
            requests = {
              cpu    = var.minio_resources.requests.cpu
              memory = var.minio_resources.requests.memory
            }
            limits = {
              cpu    = var.minio_resources.limits.cpu
              memory = var.minio_resources.limits.memory
            }
          }

          volume_mount {
            name       = "data"
            mount_path = "/data"
          }

          liveness_probe {
            http_get {
              path = "/minio/health/live"
              port = 9000
            }
            initial_delay_seconds = 30
            period_seconds        = 20
          }

          readiness_probe {
            http_get {
              path = "/minio/health/ready"
              port = 9000
            }
            initial_delay_seconds = 10
            period_seconds        = 10
          }
        }

      }
    }

    volume_claim_template {
      metadata {
        name = "data"
        labels = {
          app = "minio"
        }
      }
      spec {
        access_modes       = ["ReadWriteOnce"]
        storage_class_name = var.storage_class_name
        resources {
          requests = {
            storage = var.minio_storage_size
          }
        }
      }
    }
  }
}

# MinIO headless service
resource "kubernetes_service" "minio_headless" {
  metadata {
    name      = "minio"
    namespace = kubernetes_namespace.minio.metadata[0].name
    labels    = merge(local.common_labels, { component = "object-storage", app = "minio" })
  }

  spec {
    cluster_ip = "None"
    selector = {
      app = "minio"
    }

    port {
      name        = "api"
      port        = 9000
      target_port = "api"
      protocol    = "TCP"
    }

    port {
      name        = "console"
      port        = 9001
      target_port = "console"
      protocol    = "TCP"
    }
  }
}

# MinIO API service
resource "kubernetes_service" "minio_api" {
  metadata {
    name      = "minio-api"
    namespace = kubernetes_namespace.minio.metadata[0].name
    labels    = merge(local.common_labels, { component = "object-storage", app = "minio", service = "api" })
  }

  spec {
    type = var.minio_service_type
    selector = {
      app = "minio"
    }

    port {
      name        = "api"
      port        = 9000
      target_port = "api"
      protocol    = "TCP"
    }
  }
}

# MinIO Console service
resource "kubernetes_service" "minio_console" {
  metadata {
    name      = "minio-console"
    namespace = kubernetes_namespace.minio.metadata[0].name
    labels    = merge(local.common_labels, { component = "object-storage", app = "minio", service = "console" })
  }

  spec {
    type = var.minio_service_type
    selector = {
      app = "minio"
    }

    port {
      name        = "console"
      port        = 9001
      target_port = "console"
      protocol    = "TCP"
    }
  }
}

# ============================================================================
# Application Namespace
# ============================================================================

resource "kubernetes_namespace" "app" {
  metadata {
    name   = local.namespace
    labels = local.common_labels
  }
}

# ============================================================================
# OpenSearch Module
# ============================================================================

module "opensearch" {
  source = "../../modules/opensearch"

  name      = var.opensearch_name
  namespace = local.namespace

  # Cluster configuration
  cluster_name          = var.opensearch_cluster_name
  opensearch_version     = var.opensearch_version
  image_repository       = var.opensearch_image_repository
  deployment_mode        = var.opensearch_deployment_mode
  master_nodes           = var.opensearch_master_nodes
  hot_nodes              = var.opensearch_hot_nodes
  warm_nodes             = var.opensearch_warm_nodes
  data_nodes             = var.opensearch_data_nodes

  # Storage
  persistence_enabled = var.opensearch_persistence_enabled
  storage_class       = var.storage_class_name
  storage_size        = var.opensearch_storage_size
  storage_access_mode = "ReadWriteOnce"

  # Resources
  master_resources = var.opensearch_master_resources
  hot_node_resources = var.opensearch_hot_node_resources
  warm_node_resources = var.opensearch_warm_node_resources

  # Security
  rbac_enabled = var.opensearch_rbac_enabled
  tls_enabled  = var.opensearch_tls_enabled

  # Labels
  labels = local.common_labels

  depends_on = [
    kubernetes_namespace.app,
    helm_release.local_path_provisioner
  ]
}

# ============================================================================
# ClickHouse Module
# ============================================================================

module "clickhouse" {
  source = "../../modules/clickhouse"

  name      = var.clickhouse_name
  namespace = local.namespace

  # Cluster configuration
  clickhouse_version = var.clickhouse_version
  image_repository   = var.clickhouse_image_repository
  deployment_mode    = var.clickhouse_deployment_mode
  replicas           = var.clickhouse_replicas
  shards             = var.clickhouse_shards
  replication_factor = var.clickhouse_replication_factor

  # Storage
  persistence_enabled = var.clickhouse_persistence_enabled
  storage_class       = var.storage_class_name
  storage_size        = var.clickhouse_storage_size
  storage_access_mode = "ReadWriteOnce"

  # Resources
  resources = var.clickhouse_resources

  # Labels
  labels = local.common_labels

  depends_on = [
    kubernetes_namespace.app,
    helm_release.local_path_provisioner
  ]
}

# ============================================================================
# Object Storage Module (MinIO bucket configuration)
# ============================================================================

module "object_storage" {
  source = "../../modules/object-storage"

  bucket_name   = var.object_storage_bucket_name
  provider_type = "minio"
  endpoint      = local.minio_endpoint
  force_path_style = true

  versioning_enabled         = var.object_storage_versioning_enabled
  encryption_at_rest_enabled = var.object_storage_encryption_enabled
  access_policy_type         = "rbac"

  tags = local.common_labels

  depends_on = [
    kubernetes_stateful_set.minio
  ]
}

