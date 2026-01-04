# This module provides Kubernetes-native OpenSearch deployment
# Designed for audit logging workloads with hot/warm architecture
# Cloud-agnostic through standard Kubernetes APIs

locals {
  # Common labels for all resources
  common_labels = merge(
    var.labels,
    {
      app       = "opensearch"
      name      = var.name
      component = "search"
      managed-by = "terraform"
    }
  )

  # Cluster name
  cluster_name = var.cluster_name != "" ? var.cluster_name : "${var.name}-cluster"

  # Calculate total nodes
  total_nodes = var.deployment_mode == "single" ? 1 : (
    var.master_nodes + var.hot_nodes + var.warm_nodes + var.data_nodes
  )

  # Discovery seed hosts
  discovery_seed_hosts = length(var.discovery_seed_hosts) > 0 ? var.discovery_seed_hosts : [
    for i in range(var.master_nodes > 0 ? var.master_nodes : 1) :
    "${var.name}-master-${i}.${var.name}-headless.${var.namespace}.svc.cluster.local"
  ]

  # Generate admin password if not provided
  admin_password = var.admin_password != "" ? var.admin_password : random_password.admin_password[0].result

  # Storage class - use default if not specified
  storage_class_name = var.storage_class != "" ? var.storage_class : null
}

# Random password for admin user
resource "random_password" "admin_password" {
  count   = var.admin_password == "" ? 1 : 0
  length  = 32
  special = true
}

# Kubernetes Secret for admin credentials
resource "kubernetes_secret" "admin_credentials" {
  count = var.create_admin_secret ? 1 : 0

  metadata {
    name      = "${var.name}-admin-credentials"
    namespace = var.namespace
    labels    = local.common_labels
  }

  data = {
    username = var.admin_username
    password = local.admin_password
  }

  type = "Opaque"
}

# ConfigMap for OpenSearch configuration
resource "kubernetes_config_map" "opensearch_config" {
  metadata {
    name      = "${var.name}-config"
    namespace = var.namespace
    labels    = local.common_labels
    annotations = var.annotations
  }

  data = {
    "opensearch.yml" = <<-EOT
cluster.name: ${local.cluster_name}
node.name: ${var.name}-node
network.host: 0.0.0.0
http.port: ${var.http_port}
transport.port: ${var.transport_port}

# Discovery
discovery.seed_hosts: ${join(",", local.discovery_seed_hosts)}
cluster.initial_master_nodes: ${join(",", local.discovery_seed_hosts)}

# TLS Configuration
%{if var.tls_enabled}
plugins.security.ssl.transport.pemcert_filepath: certs/node.pem
plugins.security.ssl.transport.pemkey_filepath: certs/node-key.pem
plugins.security.ssl.transport.pemtrustedcas_filepath: certs/root-ca.pem
plugins.security.ssl.transport.enforce_hostname_verification: false
plugins.security.ssl.transport.resolve_hostname: false
plugins.security.ssl.http.enabled: true
plugins.security.ssl.http.pemcert_filepath: certs/node.pem
plugins.security.ssl.http.pemkey_filepath: certs/node-key.pem
plugins.security.ssl.http.pemtrustedcas_filepath: certs/root-ca.pem
%{endif}

# Security/RBAC
plugins.security.enabled: ${var.rbac_enabled}
plugins.security.authcz.admin_dn:
  - CN=admin,OU=SSL,O=Test,L=Test,C=DE

# Index Lifecycle Management
%{if var.ilm_enabled}
plugins.index_state_management.enabled: true
%{endif}

# Additional configuration
${join("\n", [for k, v in var.opensearch_config : "${k}: ${v}"])}
EOT
  }
}

# ConfigMap for ILM policies
resource "kubernetes_config_map" "ilm_policies" {
  count = var.ilm_enabled ? 1 : 0

  metadata {
    name      = "${var.name}-ilm-policies"
    namespace = var.namespace
    labels    = local.common_labels
  }

  data = {
    for policy_name, policy in var.ilm_policies :
    "${policy_name}.json" => jsonencode({
      policy = {
        description = "ILM policy for ${policy_name}"
        default_state = "hot"
        states = [
          {
            name = "hot"
            actions = [
              {
                rollover = {
                  max_size = policy.hot_phase.rollover.max_size
                  max_age  = policy.hot_phase.rollover.max_age
                  max_docs = policy.hot_phase.rollover.max_docs
                }
              }
            ]
            transitions = [{
              state_name = "warm"
              conditions = {
                min_age = policy.warm_phase.min_age
              }
            }]
          },
          {
            name = "warm"
            actions = [
              {
                allocate = {
                  number_of_replicas = policy.warm_phase.allocate.number_of_replicas
                }
              },
              {
                force_merge = {
                  max_num_segments = policy.warm_phase.force_merge.max_num_segments
                }
              }
            ]
            transitions = [{
              state_name = "cold"
              conditions = {
                min_age = policy.cold_phase.min_age
              }
            }]
          },
          {
            name = "cold"
            actions = []
            transitions = [{
              state_name = "delete"
              conditions = {
                min_age = policy.delete_phase.min_age
              }
            }]
          },
          {
            name = "delete"
            actions = [{
              delete = {}
            }]
          }
        ]
      }
    })
  }
}

# Master nodes StatefulSet (if multi-node)
resource "kubernetes_stateful_set" "master" {
  count = var.deployment_mode == "multi" && var.master_nodes > 0 ? 1 : 0

  metadata {
    name      = "${var.name}-master"
    namespace = var.namespace
    labels    = merge(local.common_labels, { node-type = "master" })
    annotations = var.annotations
  }

  spec {
    service_name = "${var.name}-headless"
    replicas     = var.master_nodes

    selector {
      match_labels = {
        app       = "opensearch"
        name      = var.name
        node-type = "master"
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { node-type = "master" })
        annotations = var.annotations
      }

      spec {
        security_context {
          fs_group            = var.security_context.fs_group
          run_as_non_root     = var.security_context.run_as_non_root
          supplemental_groups = [var.security_context.fs_group]
        }

        container {
          name  = "opensearch"
          image = "${var.image_repository}:${var.opensearch_version}"
          image_pull_policy = var.image_pull_policy

          ports {
            name           = "http"
            container_port = var.http_port
            protocol       = "TCP"
          }

          ports {
            name           = "transport"
            container_port = var.transport_port
            protocol       = "TCP"
          }

          env {
            name  = "cluster.name"
            value = local.cluster_name
          }

          env {
            name  = "node.name"
            value = "${var.name}-master"
          }

          env {
            name  = "node.roles"
            value = "master"
          }

          env {
            name  = "OPENSEARCH_JAVA_OPTS"
            value = "-Xms${floor(parseint(regex("(\\d+)", var.master_resources.limits.memory)[0], 10) * var.heap_size_percent / 100)}m -Xmx${floor(parseint(regex("(\\d+)", var.master_resources.limits.memory)[0], 10) * var.heap_size_percent / 100)}m"
          }

          env {
            name  = "DISCOVERY_SEED_HOSTS"
            value = join(",", local.discovery_seed_hosts)
          }

          dynamic "env" {
            for_each = var.env_vars
            content {
              name  = env.key
              value = env.value
            }
          }

          resources {
            requests = {
              cpu    = var.master_resources.requests.cpu
              memory = var.master_resources.requests.memory
            }
            limits = {
              cpu    = var.master_resources.limits.cpu
              memory = var.master_resources.limits.memory
            }
          }

          volume_mount {
            name       = "config"
            mount_path = "/usr/share/opensearch/config/opensearch.yml"
            sub_path   = "opensearch.yml"
            read_only  = true
          }

          volume_mount {
            name       = "data"
            mount_path = "/usr/share/opensearch/data"
          }

          dynamic "liveness_probe" {
            for_each = var.liveness_probe.enabled ? [1] : []
            content {
              http_get {
                path = "/_cluster/health"
                port = var.http_port
                scheme = var.tls_enabled ? "HTTPS" : "HTTP"
              }
              initial_delay_seconds = var.liveness_probe.initial_delay
              period_seconds        = var.liveness_probe.period_seconds
              timeout_seconds       = var.liveness_probe.timeout_seconds
              failure_threshold    = var.liveness_probe.failure_threshold
            }
          }

          dynamic "readiness_probe" {
            for_each = var.readiness_probe.enabled ? [1] : []
            content {
              http_get {
                path = "/_cluster/health"
                port = var.http_port
                scheme = var.tls_enabled ? "HTTPS" : "HTTP"
              }
              initial_delay_seconds = var.readiness_probe.initial_delay
              period_seconds        = var.readiness_probe.period_seconds
              timeout_seconds       = var.readiness_probe.timeout_seconds
              failure_threshold    = var.readiness_probe.failure_threshold
            }
          }
        }

        volume {
          name = "config"
          config_map {
            name = kubernetes_config_map.opensearch_config.metadata[0].name
          }
        }

        volume {
          name = "data"
          dynamic "persistent_volume_claim" {
            for_each = var.persistence_enabled ? [1] : []
            content {
              claim_name = "${var.name}-master-data"
            }
          }
          dynamic "empty_dir" {
            for_each = var.persistence_enabled ? [] : [1]
            content {
              size_limit = "10Gi"
            }
          }
        }

        node_selector = var.node_selector
        tolerations   = var.tolerations
      }
    }

    dynamic "volume_claim_template" {
      for_each = var.persistence_enabled ? [1] : []
      content {
        metadata {
          name   = "data"
          labels = merge(local.common_labels, { node-type = "master" })
        }
        spec {
          access_modes       = [var.storage_access_mode]
          storage_class_name = local.storage_class_name
          resources {
            requests = {
              storage = var.storage_size
            }
          }
        }
      }
    }
  }
}

# Hot nodes StatefulSet
resource "kubernetes_stateful_set" "hot" {
  count = var.hot_nodes > 0 ? 1 : 0

  metadata {
    name      = "${var.name}-hot"
    namespace = var.namespace
    labels    = merge(local.common_labels, { node-type = "hot" })
    annotations = var.annotations
  }

  spec {
    service_name = "${var.name}-headless"
    replicas     = var.hot_nodes

    selector {
      match_labels = {
        app       = "opensearch"
        name      = var.name
        node-type = "hot"
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { node-type = "hot" })
        annotations = var.annotations
      }

      spec {
        security_context {
          fs_group            = var.security_context.fs_group
          run_as_non_root     = var.security_context.run_as_non_root
          supplemental_groups = [var.security_context.fs_group]
        }

        container {
          name  = "opensearch"
          image = "${var.image_repository}:${var.opensearch_version}"
          image_pull_policy = var.image_pull_policy

          ports {
            name           = "http"
            container_port = var.http_port
            protocol       = "TCP"
          }

          ports {
            name           = "transport"
            container_port = var.transport_port
            protocol       = "TCP"
          }

          env {
            name  = "cluster.name"
            value = local.cluster_name
          }

          env {
            name  = "node.name"
            value = "${var.name}-hot"
          }

          env {
            name  = "node.roles"
            value = var.deployment_mode == "single" ? "master,data,ingest" : "data,ingest"
          }

          env {
            name  = "node.attr.box_type"
            value = "hot"
          }

          env {
            name  = "OPENSEARCH_JAVA_OPTS"
            value = "-Xms${floor(parseint(regex("(\\d+)", var.hot_node_resources.limits.memory)[0], 10) * var.heap_size_percent / 100)}m -Xmx${floor(parseint(regex("(\\d+)", var.hot_node_resources.limits.memory)[0], 10) * var.heap_size_percent / 100)}m"
          }

          env {
            name  = "DISCOVERY_SEED_HOSTS"
            value = join(",", local.discovery_seed_hosts)
          }

          dynamic "env" {
            for_each = var.env_vars
            content {
              name  = env.key
              value = env.value
            }
          }

          resources {
            requests = {
              cpu    = var.hot_node_resources.requests.cpu
              memory = var.hot_node_resources.requests.memory
            }
            limits = {
              cpu    = var.hot_node_resources.limits.cpu
              memory = var.hot_node_resources.limits.memory
            }
          }

          volume_mount {
            name       = "config"
            mount_path = "/usr/share/opensearch/config/opensearch.yml"
            sub_path   = "opensearch.yml"
            read_only  = true
          }

          volume_mount {
            name       = "data"
            mount_path = "/usr/share/opensearch/data"
          }

          dynamic "liveness_probe" {
            for_each = var.liveness_probe.enabled ? [1] : []
            content {
              http_get {
                path = "/_cluster/health"
                port = var.http_port
                scheme = var.tls_enabled ? "HTTPS" : "HTTP"
              }
              initial_delay_seconds = var.liveness_probe.initial_delay
              period_seconds        = var.liveness_probe.period_seconds
              timeout_seconds       = var.liveness_probe.timeout_seconds
              failure_threshold    = var.liveness_probe.failure_threshold
            }
          }

          dynamic "readiness_probe" {
            for_each = var.readiness_probe.enabled ? [1] : []
            content {
              http_get {
                path = "/_cluster/health"
                port = var.http_port
                scheme = var.tls_enabled ? "HTTPS" : "HTTP"
              }
              initial_delay_seconds = var.readiness_probe.initial_delay
              period_seconds        = var.readiness_probe.period_seconds
              timeout_seconds       = var.readiness_probe.timeout_seconds
              failure_threshold    = var.readiness_probe.failure_threshold
            }
          }
        }

        volume {
          name = "config"
          config_map {
            name = kubernetes_config_map.opensearch_config.metadata[0].name
          }
        }

        volume {
          name = "data"
          dynamic "persistent_volume_claim" {
            for_each = var.persistence_enabled ? [1] : []
            content {
              claim_name = "${var.name}-hot-data"
            }
          }
          dynamic "empty_dir" {
            for_each = var.persistence_enabled ? [] : [1]
            content {
              size_limit = "10Gi"
            }
          }
        }

        node_selector = length(var.hot_node_selector) > 0 ? var.hot_node_selector : var.node_selector
        tolerations   = var.tolerations
      }
    }

    dynamic "volume_claim_template" {
      for_each = var.persistence_enabled ? [1] : []
      content {
        metadata {
          name   = "data"
          labels = merge(local.common_labels, { node-type = "hot" })
        }
        spec {
          access_modes       = [var.storage_access_mode]
          storage_class_name = local.storage_class_name
          resources {
            requests = {
              storage = var.storage_size
            }
          }
        }
      }
    }
  }
}

# Warm nodes StatefulSet
resource "kubernetes_stateful_set" "warm" {
  count = var.warm_nodes > 0 ? 1 : 0

  metadata {
    name      = "${var.name}-warm"
    namespace = var.namespace
    labels    = merge(local.common_labels, { node-type = "warm" })
    annotations = var.annotations
  }

  spec {
    service_name = "${var.name}-headless"
    replicas     = var.warm_nodes

    selector {
      match_labels = {
        app       = "opensearch"
        name      = var.name
        node-type = "warm"
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { node-type = "warm" })
        annotations = var.annotations
      }

      spec {
        security_context {
          fs_group            = var.security_context.fs_group
          run_as_non_root     = var.security_context.run_as_non_root
          supplemental_groups = [var.security_context.fs_group]
        }

        container {
          name  = "opensearch"
          image = "${var.image_repository}:${var.opensearch_version}"
          image_pull_policy = var.image_pull_policy

          ports {
            name           = "http"
            container_port = var.http_port
            protocol       = "TCP"
          }

          ports {
            name           = "transport"
            container_port = var.transport_port
            protocol       = "TCP"
          }

          env {
            name  = "cluster.name"
            value = local.cluster_name
          }

          env {
            name  = "node.name"
            value = "${var.name}-warm"
          }

          env {
            name  = "node.roles"
            value = "data"
          }

          env {
            name  = "node.attr.box_type"
            value = "warm"
          }

          env {
            name  = "OPENSEARCH_JAVA_OPTS"
            value = "-Xms${floor(parseint(regex("(\\d+)", var.warm_node_resources.limits.memory)[0], 10) * var.heap_size_percent / 100)}m -Xmx${floor(parseint(regex("(\\d+)", var.warm_node_resources.limits.memory)[0], 10) * var.heap_size_percent / 100)}m"
          }

          env {
            name  = "DISCOVERY_SEED_HOSTS"
            value = join(",", local.discovery_seed_hosts)
          }

          dynamic "env" {
            for_each = var.env_vars
            content {
              name  = env.key
              value = env.value
            }
          }

          resources {
            requests = {
              cpu    = var.warm_node_resources.requests.cpu
              memory = var.warm_node_resources.requests.memory
            }
            limits = {
              cpu    = var.warm_node_resources.limits.cpu
              memory = var.warm_node_resources.limits.memory
            }
          }

          volume_mount {
            name       = "config"
            mount_path = "/usr/share/opensearch/config/opensearch.yml"
            sub_path   = "opensearch.yml"
            read_only  = true
          }

          volume_mount {
            name       = "data"
            mount_path = "/usr/share/opensearch/data"
          }

          dynamic "liveness_probe" {
            for_each = var.liveness_probe.enabled ? [1] : []
            content {
              http_get {
                path = "/_cluster/health"
                port = var.http_port
                scheme = var.tls_enabled ? "HTTPS" : "HTTP"
              }
              initial_delay_seconds = var.liveness_probe.initial_delay
              period_seconds        = var.liveness_probe.period_seconds
              timeout_seconds       = var.liveness_probe.timeout_seconds
              failure_threshold    = var.liveness_probe.failure_threshold
            }
          }

          dynamic "readiness_probe" {
            for_each = var.readiness_probe.enabled ? [1] : []
            content {
              http_get {
                path = "/_cluster/health"
                port = var.http_port
                scheme = var.tls_enabled ? "HTTPS" : "HTTP"
              }
              initial_delay_seconds = var.readiness_probe.initial_delay
              period_seconds        = var.readiness_probe.period_seconds
              timeout_seconds       = var.readiness_probe.timeout_seconds
              failure_threshold    = var.readiness_probe.failure_threshold
            }
          }
        }

        volume {
          name = "config"
          config_map {
            name = kubernetes_config_map.opensearch_config.metadata[0].name
          }
        }

        volume {
          name = "data"
          dynamic "persistent_volume_claim" {
            for_each = var.persistence_enabled ? [1] : []
            content {
              claim_name = "${var.name}-warm-data"
            }
          }
          dynamic "empty_dir" {
            for_each = var.persistence_enabled ? [] : [1]
            content {
              size_limit = "10Gi"
            }
          }
        }

        node_selector = length(var.warm_node_selector) > 0 ? var.warm_node_selector : var.node_selector
        tolerations   = var.tolerations
      }
    }

    dynamic "volume_claim_template" {
      for_each = var.persistence_enabled ? [1] : []
      content {
        metadata {
          name   = "data"
          labels = merge(local.common_labels, { node-type = "warm" })
        }
        spec {
          access_modes       = [var.storage_access_mode]
          storage_class_name = local.storage_class_name
          resources {
            requests = {
              storage = var.storage_size
            }
          }
        }
      }
    }
  }
}

# Headless Service for StatefulSet
resource "kubernetes_service" "opensearch_headless" {
  metadata {
    name      = "${var.name}-headless"
    namespace = var.namespace
    labels    = local.common_labels
    annotations = var.annotations
  }

  spec {
    cluster_ip = "None"
    selector = {
      app  = "opensearch"
      name = var.name
    }

    port {
      name        = "http"
      port        = var.http_port
      target_port = "http"
      protocol    = "TCP"
    }

    port {
      name        = "transport"
      port        = var.transport_port
      target_port = "transport"
      protocol    = "TCP"
    }
  }
}

# Service for HTTP endpoint
resource "kubernetes_service" "opensearch_http" {
  metadata {
    name        = "${var.name}-http"
    namespace   = var.namespace
    labels      = merge(local.common_labels, { service = "http" })
    annotations = merge(var.service_annotations, var.annotations)
  }

  spec {
    type = var.service_type
    selector = {
      app  = "opensearch"
      name = var.name
    }

    port {
      name        = "http"
      port        = var.http_port
      target_port = "http"
      protocol    = "TCP"
    }
  }
}

# Pod Disruption Budget
resource "kubernetes_pod_disruption_budget" "opensearch" {
  count = var.pod_disruption_budget.enabled ? 1 : 0

  metadata {
    name      = var.name
    namespace = var.namespace
    labels    = local.common_labels
  }

  spec {
    dynamic "min_available" {
      for_each = var.pod_disruption_budget.min_available > 0 ? [1] : []
      content {
        min_available = var.pod_disruption_budget.min_available
      }
    }

    dynamic "max_unavailable" {
      for_each = var.pod_disruption_budget.max_unavailable > 0 && var.pod_disruption_budget.min_available == 0 ? [1] : []
      content {
        max_unavailable = var.pod_disruption_budget.max_unavailable
      }
    }

    selector {
      match_labels = {
        app  = "opensearch"
        name = var.name
      }
    }
  }
}

