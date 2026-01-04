# This module provides Kubernetes-native ClickHouse deployment
# Uses StatefulSets for stateful, high-volume analytics workloads
# Cloud-agnostic through standard Kubernetes APIs

locals {
  # Common labels for all resources
  common_labels = merge(
    var.labels,
    {
      app       = "clickhouse"
      name      = var.name
      component = "database"
      managed-by = "terraform"
    }
  )

  # Calculate replica count based on deployment mode
  statefulset_replicas = var.deployment_mode == "cluster" ? var.shards * var.replication_factor : var.replicas

  # Generate ClickHouse configuration XML
  # Base configuration with ports, logging, and paths
  clickhouse_config_base = <<-EOT
<?xml version="1.0"?>
<clickhouse>
    <http_port>${var.http_port}</http_port>
    <tcp_port>${var.native_tcp_port}</tcp_port>
    <interserver_http_port>${var.interserver_http_port}</interserver_http_port>
    <listen_host>::</listen_host>
    <max_connections>4096</max_connections>
    <keep_alive_timeout>3</keep_alive_timeout>
    <max_concurrent_queries>100</max_concurrent_queries>
    <uncompressed_cache_size>8589934592</uncompressed_cache_size>
    <mark_cache_size>5368709120</mark_cache_size>
    <path>/var/lib/clickhouse/</path>
    <tmp_path>/var/lib/clickhouse/tmp/</tmp_path>
    <user_files_path>/var/lib/clickhouse/user_files/</user_files_path>
    <format_schema_path>/var/lib/clickhouse/format_schemas/</format_schema_path>
    <timezone>UTC</timezone>
    <log_level>${var.log_level}</log_level>
    <logger>
        <level>${var.log_level}</level>
        <log>/var/log/clickhouse-server/clickhouse-server.log</log>
        <errorlog>/var/log/clickhouse-server/clickhouse-server.err.log</errorlog>
        <size>1000M</size>
        <count>10</count>
    </logger>
EOT

  # Prometheus metrics configuration
  clickhouse_config_prometheus = var.metrics_enabled ? <<-EOT
    <prometheus>
        <endpoint>/metrics</endpoint>
        <port>${var.metrics_port}</port>
        <metrics>true</metrics>
        <events>true</events>
        <asynchronous_metrics>true</asynchronous_metrics>
    </prometheus>
EOT
  : ""

  # Remote servers configuration (for cluster mode)
  clickhouse_config_remote_servers = length(var.remote_servers_config) > 0 ? <<-EOT
    <remote_servers>
        <!-- Remote servers configuration should be provided via var.remote_servers_config -->
        <!-- This is a placeholder - actual cluster configuration should be injected -->
    </remote_servers>
EOT
  : ""

  # Complete ClickHouse configuration
  clickhouse_config_xml = <<-EOT
${local.clickhouse_config_base}
${local.clickhouse_config_prometheus}
${local.clickhouse_config_remote_servers}
    <users_config>users.xml</users_config>
    <profiles>
        <default>
            <max_memory_usage>10000000000</max_memory_usage>
            <use_uncompressed_cache>0</use_uncompressed_cache>
            <load_balancing>random</load_balancing>
        </default>
    </profiles>
</clickhouse>
EOT

  # Generate users configuration XML
  users_xml = <<-EOT
<?xml version="1.0"?>
<clickhouse>
    <users>
        <default>
            <password></password>
            <profile>default</profile>
            <quota>default</quota>
            <networks>
                <ip>::/0</ip>
            </networks>
        </default>
    </users>
    <quotas>
        <default>
            <interval>
                <duration>3600</duration>
                <queries>0</queries>
                <errors>0</errors>
                <result_rows>0</result_rows>
                <read_rows>0</read_rows>
                <execution_time>0</execution_time>
            </interval>
        </default>
    </quotas>
</clickhouse>
EOT

  # Storage class - use default if not specified
  storage_class_name = var.storage_class != "" ? var.storage_class : null
}

# ConfigMap for ClickHouse configuration
resource "kubernetes_config_map" "clickhouse_config" {
  metadata {
    name      = "${var.name}-config"
    namespace = var.namespace
    labels    = local.common_labels
    annotations = var.annotations
  }

  data = {
    "config.xml" = local.clickhouse_config_xml
    "users.xml"  = local.users_xml
  }
}

# StatefulSet for ClickHouse
resource "kubernetes_stateful_set" "clickhouse" {
  metadata {
    name      = var.name
    namespace = var.namespace
    labels    = local.common_labels
    annotations = var.annotations
  }

  spec {
    service_name = "${var.name}-headless"
    replicas     = local.statefulset_replicas

    selector {
      match_labels = {
        app  = "clickhouse"
        name = var.name
      }
    }

    template {
      metadata {
        labels = local.common_labels
        annotations = var.annotations
      }

      spec {
        security_context {
          fs_group            = var.security_context.fs_group
          run_as_non_root     = var.security_context.run_as_non_root
          supplemental_groups = [var.security_context.fs_group]
        }

        container {
          name  = "clickhouse"
          image = "${var.image_repository}:${var.clickhouse_version}"
          image_pull_policy = var.image_pull_policy

          ports {
            name           = "http"
            container_port = var.http_port
            protocol       = "TCP"
          }

          ports {
            name           = "native"
            container_port = var.native_tcp_port
            protocol       = "TCP"
          }

          ports {
            name           = "interserver"
            container_port = var.interserver_http_port
            protocol       = "TCP"
          }

          dynamic "ports" {
            for_each = var.metrics_enabled ? [1] : []
            content {
              name           = "metrics"
              container_port = var.metrics_port
              protocol       = "TCP"
            }
          }

          resources {
            requests = {
              cpu    = var.resources.requests.cpu
              memory = var.resources.requests.memory
            }
            limits = {
              cpu    = var.resources.limits.cpu
              memory = var.resources.limits.memory
            }
          }

          volume_mount {
            name       = "config"
            mount_path = "/etc/clickhouse-server/config.d"
            read_only  = true
          }

          volume_mount {
            name       = "data"
            mount_path = "/var/lib/clickhouse"
          }

          volume_mount {
            name       = "logs"
            mount_path = "/var/log/clickhouse-server"
          }

          env {
            name  = "CLICKHOUSE_DB"
            value = "default"
          }

          env {
            name  = "CLICKHOUSE_USER"
            value = "default"
          }

          dynamic "env" {
            for_each = var.env_vars
            content {
              name  = env.key
              value = env.value
            }
          }

          dynamic "liveness_probe" {
            for_each = var.liveness_probe.enabled ? [1] : []
            content {
              http_get {
                path = "/ping"
                port = var.http_port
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
                path = "/ping"
                port = var.http_port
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
            name = kubernetes_config_map.clickhouse_config.metadata[0].name
          }
        }

        volume {
          name = "data"
          dynamic "persistent_volume_claim" {
            for_each = var.persistence_enabled ? [1] : []
            content {
              claim_name = "${var.name}-data"
            }
          }
          dynamic "empty_dir" {
            for_each = var.persistence_enabled ? [] : [1]
            content {
              size_limit = "10Gi"
            }
          }
        }

        volume {
          name = "logs"
          empty_dir {}
        }

        node_selector = var.node_selector

        dynamic "tolerations" {
          for_each = var.tolerations
          content {
            key      = tolerations.value.key
            operator = tolerations.value.operator
            value    = tolerations.value.value
            effect   = tolerations.value.effect
          }
        }

        dynamic "affinity" {
          for_each = length(var.affinity) > 0 ? [var.affinity] : []
          content {
            pod_anti_affinity {
              preferred_during_scheduling_ignored_during_execution {
                weight = 100
                pod_affinity_term {
                  label_selector {
                    match_expressions {
                      key      = "app"
                      operator = "In"
                      values   = ["clickhouse"]
                    }
                  }
                  topology_key = "kubernetes.io/hostname"
                }
              }
            }
          }
        }
      }
    }

    dynamic "volume_claim_template" {
      for_each = var.persistence_enabled ? [1] : []
      content {
        metadata {
          name   = "data"
          labels = local.common_labels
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
resource "kubernetes_service" "clickhouse_headless" {
  metadata {
    name      = "${var.name}-headless"
    namespace = var.namespace
    labels    = local.common_labels
    annotations = var.annotations
  }

  spec {
    cluster_ip = "None"
    selector = {
      app  = "clickhouse"
      name = var.name
    }

    port {
      name        = "http"
      port        = var.http_port
      target_port = "http"
      protocol    = "TCP"
    }

    port {
      name        = "native"
      port        = var.native_tcp_port
      target_port = "native"
      protocol    = "TCP"
    }

    port {
      name        = "interserver"
      port        = var.interserver_http_port
      target_port = "interserver"
      protocol    = "TCP"
    }

    dynamic "port" {
      for_each = var.metrics_enabled ? [1] : []
      content {
        name        = "metrics"
        port        = var.metrics_port
        target_port = "metrics"
        protocol    = "TCP"
      }
    }
  }
}

# Service for HTTP endpoint
resource "kubernetes_service" "clickhouse_http" {
  metadata {
    name        = "${var.name}-http"
    namespace   = var.namespace
    labels      = merge(local.common_labels, { service = "http" })
    annotations = merge(var.service_annotations, var.annotations)
  }

  spec {
    type = var.service_type
    selector = {
      app  = "clickhouse"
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

# Service for Native TCP endpoint
resource "kubernetes_service" "clickhouse_native" {
  metadata {
    name        = "${var.name}-native"
    namespace   = var.namespace
    labels      = merge(local.common_labels, { service = "native" })
    annotations = merge(var.service_annotations, var.annotations)
  }

  spec {
    type = var.service_type
    selector = {
      app  = "clickhouse"
      name = var.name
    }

    port {
      name        = "native"
      port        = var.native_tcp_port
      target_port = "native"
      protocol    = "TCP"
    }
  }
}

# Pod Disruption Budget
resource "kubernetes_pod_disruption_budget" "clickhouse" {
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
        app  = "clickhouse"
        name = var.name
      }
    }
  }
}

