# This module provides Kubernetes-native observability stack
# Includes Prometheus (metrics), Grafana (dashboards), and logging
# Integrates with OpenSearch and ClickHouse
# Cloud-agnostic through standard Kubernetes APIs

locals {
  # Common labels for all resources
  common_labels = merge(
    var.labels,
    {
      app       = "observability"
      name      = var.name
      component = "monitoring"
      managed-by = "terraform"
    }
  )

  # Generate admin password if not provided
  grafana_admin_password = var.grafana_admin_password != "" ? var.grafana_admin_password : random_password.grafana_password[0].result

  # Storage class names
  prometheus_storage_class = var.prometheus_storage_class != "" ? var.prometheus_storage_class : null
  grafana_storage_class   = var.grafana_storage_class != "" ? var.grafana_storage_class : null
}

# Random password for Grafana admin
resource "random_password" "grafana_password" {
  count   = var.grafana_enabled && var.grafana_admin_password == "" ? 1 : 0
  length  = 32
  special = true
}

# Kubernetes Secret for Grafana admin credentials
resource "kubernetes_secret" "grafana_credentials" {
  count = var.grafana_enabled ? 1 : 0

  metadata {
    name      = "${var.name}-grafana-credentials"
    namespace = var.namespace
    labels    = local.common_labels
  }

  data = {
    admin-user     = var.grafana_admin_username
    admin-password = local.grafana_admin_password
  }

  type = "Opaque"
}

# ConfigMap for Prometheus configuration
resource "kubernetes_config_map" "prometheus_config" {
  count = var.prometheus_enabled ? 1 : 0

  metadata {
    name      = "${var.name}-prometheus-config"
    namespace = var.namespace
    labels    = merge(local.common_labels, { component = "prometheus" })
    annotations = var.annotations
  }

  data = {
    "prometheus.yml" = <<-EOT
global:
  scrape_interval: ${var.prometheus_scrape_interval}
  evaluation_interval: ${var.prometheus_evaluation_interval}
  external_labels:
    cluster: '${var.name}'
    environment: 'production'

scrape_configs:
  # Scrape Prometheus itself
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  # Kubernetes API server
  - job_name: 'kubernetes-apiservers'
    kubernetes_sd_configs:
      - role: endpoints
    scheme: https
    tls_config:
      ca_file: /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
    bearer_token_file: /var/run/secrets/kubernetes.io/serviceaccount/token
    relabel_configs:
      - source_labels: [__meta_kubernetes_namespace, __meta_kubernetes_service_name, __meta_kubernetes_endpoint_port_name]
        action: keep
        regex: default;kubernetes;https

  # Kubernetes nodes
  - job_name: 'kubernetes-nodes'
    kubernetes_sd_configs:
      - role: node
    scheme: https
    tls_config:
      ca_file: /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
    bearer_token_file: /var/run/secrets/kubernetes.io/serviceaccount/token
    relabel_configs:
      - action: labelmap
        regex: __meta_kubernetes_node_label_(.+)

  # Kubernetes pods
  - job_name: 'kubernetes-pods'
    kubernetes_sd_configs:
      - role: pod
    relabel_configs:
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
        action: keep
        regex: true
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_path]
        action: replace
        target_label: __metrics_path__
        regex: (.+)
      - source_labels: [__address__, __meta_kubernetes_pod_annotation_prometheus_io_port]
        action: replace
        regex: ([^:]+)(?::\d+)?;(\d+)
        replacement: $1:$2
        target_label: __address__
      - action: labelmap
        regex: __meta_kubernetes_pod_label_(.+)
      - source_labels: [__meta_kubernetes_namespace]
        action: replace
        target_label: kubernetes_namespace
      - source_labels: [__meta_kubernetes_pod_name]
        action: replace
        target_label: kubernetes_pod_name

  # ClickHouse metrics (if endpoint provided)
  %{if var.clickhouse_endpoint != ""}
  - job_name: 'clickhouse'
    static_configs:
      - targets: ['${var.clickhouse_endpoint}']
  %{endif}

  # Additional scrape configs
  ${join("\n  ", [for config in var.additional_scrape_configs : yamlencode(config)])}
EOT
  }
}

# ConfigMap for Grafana datasources
resource "kubernetes_config_map" "grafana_datasources" {
  count = var.grafana_enabled ? 1 : 0

  metadata {
    name      = "${var.name}-grafana-datasources"
    namespace = var.namespace
    labels    = merge(local.common_labels, { component = "grafana" })
  }

  data = {
    "datasources.yaml" = <<-EOT
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://${var.name}-prometheus.${var.namespace}.svc.cluster.local:${var.prometheus_port}
    isDefault: true
    editable: true

  %{if var.clickhouse_endpoint != ""}
  - name: ClickHouse
    type: vertamedia-clickhouse-datasource
    access: proxy
    url: http://${var.clickhouse_endpoint}
    database: ${var.clickhouse_database}
    editable: true
  %{endif}

  %{if var.opensearch_endpoint != ""}
  - name: OpenSearch
    type: opensearch
    access: proxy
    url: ${var.opensearch_tls_enabled ? "https" : "http"}://${var.opensearch_endpoint}
    basicAuth: true
    basicAuthUser: ${var.opensearch_username}
    secureJsonData:
      basicAuthPassword: "${var.opensearch_password}"
    jsonData:
      index: ${var.opensearch_index_prefix}-*
      timeField: "@timestamp"
      version: "1.0.0"
    editable: true
  %{endif}

  ${join("\n  ", [for ds in var.grafana_datasources : yamlencode(ds)])}
EOT
  }
}

# ConfigMap for Fluent Bit configuration
resource "kubernetes_config_map" "fluent_bit_config" {
  count = var.logging_enabled && var.logging_type == "fluent-bit" ? 1 : 0

  metadata {
    name      = "${var.name}-fluent-bit-config"
    namespace = var.namespace
    labels    = merge(local.common_labels, { component = "logging" })
  }

  data = {
    "fluent-bit.conf" = <<-EOT
[SERVICE]
    Flush         1
    Log_Level     info
    Daemon        off
    Parsers_File  parsers.conf

[INPUT]
    Name              tail
    Path              /var/log/containers/*.log
    Parser            docker
    Tag               kube.*
    Refresh_Interval  5
    Mem_Buf_Limit     50MB
    Skip_Long_Lines   On

[FILTER]
    Name                kubernetes
    Match               kube.*
    Kube_URL            https://kubernetes.default.svc:443
    Kube_CA_File        /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
    Kube_Token_File     /var/run/secrets/kubernetes.io/serviceaccount/token
    Kube_Tag_Prefix     kube.var.log.containers.
    Merge_Log           On
    Keep_Log            Off
    K8S-Logging.Parser  On
    K8S-Logging.Exclude Off

[OUTPUT]
    Name  opensearch
    Match *
    Host  ${replace(replace(var.opensearch_endpoint, "https://", ""), "http://", "")}
    Port  ${var.opensearch_tls_enabled ? "443" : "9200"}
    Index ${var.opensearch_index_prefix}
    Type  _doc
    HTTP_User ${var.opensearch_username}
    HTTP_Passwd ${var.opensearch_password}
    TLS     ${var.opensearch_tls_enabled ? "On" : "Off"}
    TLS_Verify Off
EOT

    "parsers.conf" = <<-EOT
[PARSER]
    Name        docker
    Format      json
    Time_Key    time
    Time_Format %Y-%m-%dT%H:%M:%S.%L
    Time_Keep   On
EOT
  }
}

# Prometheus StatefulSet
resource "kubernetes_stateful_set" "prometheus" {
  count = var.prometheus_enabled ? 1 : 0

  metadata {
    name      = "${var.name}-prometheus"
    namespace = var.namespace
    labels    = merge(local.common_labels, { component = "prometheus" })
    annotations = var.annotations
  }

  spec {
    service_name = "${var.name}-prometheus"
    replicas     = 1

    selector {
      match_labels = {
        app       = "observability"
        component = "prometheus"
        name      = var.name
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { component = "prometheus" })
        annotations = var.annotations
      }

      spec {
        container {
          name  = "prometheus"
          image = "${var.prometheus_image_repository}:${var.prometheus_version}"
          image_pull_policy = "IfNotPresent"

          ports {
            name           = "http"
            container_port = var.prometheus_port
            protocol       = "TCP"
          }

          args = [
            "--config.file=/etc/prometheus/prometheus.yml",
            "--storage.tsdb.path=/prometheus",
            "--storage.tsdb.retention.time=${var.prometheus_retention}",
            "--web.console.libraries=/usr/share/prometheus/console_libraries",
            "--web.console.templates=/usr/share/prometheus/consoles",
            "--web.enable-lifecycle"
          ]

          resources {
            requests = {
              cpu    = var.prometheus_resources.requests.cpu
              memory = var.prometheus_resources.requests.memory
            }
            limits = {
              cpu    = var.prometheus_resources.limits.cpu
              memory = var.prometheus_resources.limits.memory
            }
          }

          volume_mount {
            name       = "config"
            mount_path = "/etc/prometheus"
            read_only  = true
          }

          volume_mount {
            name       = "data"
            mount_path = "/prometheus"
          }

          liveness_probe {
            http_get {
              path = "/-/healthy"
              port = var.prometheus_port
            }
            initial_delay_seconds = 30
            period_seconds        = 10
            timeout_seconds      = 5
            failure_threshold    = 3
          }

          readiness_probe {
            http_get {
              path = "/-/ready"
              port = var.prometheus_port
            }
            initial_delay_seconds = 10
            period_seconds        = 5
            timeout_seconds       = 3
            failure_threshold    = 3
          }
        }

        volume {
          name = "config"
          config_map {
            name = kubernetes_config_map.prometheus_config[0].metadata[0].name
          }
        }

        volume {
          name = "data"
        }

        service_account_name = "${var.name}-prometheus"
        node_selector        = var.node_selector
        tolerations          = var.tolerations
      }
    }

    volume_claim_template {
      metadata {
        name   = "data"
        labels = merge(local.common_labels, { component = "prometheus" })
      }
      spec {
        access_modes       = ["ReadWriteOnce"]
        storage_class_name = local.prometheus_storage_class
        resources {
          requests = {
            storage = var.prometheus_storage_size
          }
        }
      }
    }
  }
}

# Prometheus Service
resource "kubernetes_service" "prometheus" {
  count = var.prometheus_enabled ? 1 : 0

  metadata {
    name        = "${var.name}-prometheus"
    namespace   = var.namespace
    labels      = merge(local.common_labels, { component = "prometheus" })
    annotations = var.annotations
  }

  spec {
    type = var.service_type
    selector = {
      app       = "observability"
      component = "prometheus"
      name      = var.name
    }

    port {
      name        = "http"
      port        = var.prometheus_port
      target_port = "http"
      protocol    = "TCP"
    }
  }
}

# Grafana Deployment
resource "kubernetes_deployment" "grafana" {
  count = var.grafana_enabled ? 1 : 0

  metadata {
    name      = "${var.name}-grafana"
    namespace = var.namespace
    labels    = merge(local.common_labels, { component = "grafana" })
    annotations = var.annotations
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app       = "observability"
        component = "grafana"
        name      = var.name
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { component = "grafana" })
        annotations = var.annotations
      }

      spec {
        container {
          name  = "grafana"
          image = "${var.grafana_image_repository}:${var.grafana_version}"
          image_pull_policy = "IfNotPresent"

          ports {
            name           = "http"
            container_port = var.grafana_port
            protocol       = "TCP"
          }

          env {
            name  = "GF_SECURITY_ADMIN_USER"
            value = var.grafana_admin_username
          }

          env {
            name = "GF_SECURITY_ADMIN_PASSWORD"
            value_from {
              secret_key_ref {
                name = kubernetes_secret.grafana_credentials[0].metadata[0].name
                key  = "admin-password"
              }
            }
          }

          env {
            name  = "GF_SERVER_PROTOCOL"
            value = var.tls_enabled ? "https" : "http"
          }

          env {
            name  = "GF_SERVER_CERT_FILE"
            value = var.tls_enabled ? "/etc/grafana/tls/tls.crt" : ""
          }

          env {
            name  = "GF_SERVER_KEY_FILE"
            value = var.tls_enabled ? "/etc/grafana/tls/tls.key" : ""
          }

          env {
            name  = "GF_PATHS_PROVISIONING"
            value = "/etc/grafana/provisioning"
          }

          dynamic "env" {
            for_each = var.environment_vars
            content {
              name  = env.key
              value = env.value
            }
          }

          resources {
            requests = {
              cpu    = var.grafana_resources.requests.cpu
              memory = var.grafana_resources.requests.memory
            }
            limits = {
              cpu    = var.grafana_resources.limits.cpu
              memory = var.grafana_resources.limits.memory
            }
          }

          volume_mount {
            name       = "datasources"
            mount_path = "/etc/grafana/provisioning/datasources"
            read_only  = true
          }

          volume_mount {
            name       = "dashboards"
            mount_path = "/etc/grafana/provisioning/dashboards"
            read_only  = true
          }

          volume_mount {
            name       = "data"
            mount_path = "/var/lib/grafana"
          }

          dynamic "volume_mount" {
            for_each = var.tls_enabled && var.tls_certificate_secret != "" ? [1] : []
            content {
              name       = "tls"
              mount_path = "/etc/grafana/tls"
              read_only  = true
            }
          }

          liveness_probe {
            http_get {
              path = "/api/health"
              port = var.grafana_port
            }
            initial_delay_seconds = 60
            period_seconds        = 10
            timeout_seconds      = 5
            failure_threshold    = 3
          }

          readiness_probe {
            http_get {
              path = "/api/health"
              port = var.grafana_port
            }
            initial_delay_seconds = 30
            period_seconds        = 5
            timeout_seconds      = 3
            failure_threshold    = 3
          }
        }

        volume {
          name = "datasources"
          config_map {
            name = kubernetes_config_map.grafana_datasources[0].metadata[0].name
          }
        }

        volume {
          name = "dashboards"
          config_map {
            name = "${var.name}-grafana-dashboards"
          }
        }

        volume {
          name = "data"
          persistent_volume_claim {
            claim_name = "${var.name}-grafana-data"
          }
        }

        dynamic "volume" {
          for_each = var.tls_enabled && var.tls_certificate_secret != "" ? [1] : []
          content {
            name = "tls"
            secret {
              secret_name = var.tls_certificate_secret
            }
          }
        }

        node_selector = var.node_selector
        tolerations   = var.tolerations
      }
    }
  }
}

# Grafana PersistentVolumeClaim
resource "kubernetes_persistent_volume_claim" "grafana_data" {
  count = var.grafana_enabled ? 1 : 0

  metadata {
    name      = "${var.name}-grafana-data"
    namespace = var.namespace
    labels    = merge(local.common_labels, { component = "grafana" })
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = local.grafana_storage_class
    resources {
      requests = {
        storage = var.grafana_storage_size
      }
    }
  }
}

# Grafana Service
resource "kubernetes_service" "grafana" {
  count = var.grafana_enabled ? 1 : 0

  metadata {
    name        = "${var.name}-grafana"
    namespace   = var.namespace
    labels      = merge(local.common_labels, { component = "grafana" })
    annotations = var.annotations
  }

  spec {
    type = var.service_type
    selector = {
      app       = "observability"
      component = "grafana"
      name      = var.name
    }

    port {
      name        = "http"
      port        = var.grafana_port
      target_port = "http"
      protocol    = "TCP"
    }
  }
}

# Fluent Bit DaemonSet
resource "kubernetes_daemon_set" "fluent_bit" {
  count = var.logging_enabled && var.logging_type == "fluent-bit" ? 1 : 0

  metadata {
    name      = "${var.name}-fluent-bit"
    namespace = var.namespace
    labels    = merge(local.common_labels, { component = "logging" })
    annotations = var.annotations
  }

  spec {
    selector {
      match_labels = {
        app       = "observability"
        component = "logging"
        name      = var.name
      }
    }

    template {
      metadata {
        labels = merge(local.common_labels, { component = "logging" })
        annotations = var.annotations
      }

      spec {
        container {
          name  = "fluent-bit"
          image = "${var.logging_image_repository}:${var.logging_version}"
          image_pull_policy = "IfNotPresent"

          resources {
            requests = {
              cpu    = var.logging_resources.requests.cpu
              memory = var.logging_resources.requests.memory
            }
            limits = {
              cpu    = var.logging_resources.limits.cpu
              memory = var.logging_resources.limits.memory
            }
          }

          volume_mount {
            name       = "config"
            mount_path = "/fluent-bit/etc"
            read_only  = true
          }

          volume_mount {
            name       = "varlog"
            mount_path = "/var/log"
            read_only  = true
          }

          volume_mount {
            name       = "varlibdockercontainers"
            mount_path = "/var/lib/docker/containers"
            read_only  = true
          }
        }

        volume {
          name = "config"
          config_map {
            name = kubernetes_config_map.fluent_bit_config[0].metadata[0].name
          }
        }

        volume {
          name = "varlog"
          host_path {
            path = "/var/log"
            type = "Directory"
          }
        }

        volume {
          name = "varlibdockercontainers"
          host_path {
            path = "/var/lib/docker/containers"
            type = "Directory"
          }
        }

        service_account_name = "${var.name}-fluent-bit"
        node_selector        = var.node_selector
        tolerations          = var.tolerations
      }
    }
  }
}

# Service Accounts
resource "kubernetes_service_account" "prometheus" {
  count = var.prometheus_enabled ? 1 : 0

  metadata {
    name      = "${var.name}-prometheus"
    namespace = var.namespace
    labels    = local.common_labels
  }
}

resource "kubernetes_service_account" "fluent_bit" {
  count = var.logging_enabled && var.logging_type == "fluent-bit" ? 1 : 0

  metadata {
    name      = "${var.name}-fluent-bit"
    namespace = var.namespace
    labels    = local.common_labels
  }
}

# Ingress for Grafana (if enabled)
resource "kubernetes_ingress_v1" "grafana" {
  count = var.grafana_enabled && var.ingress_enabled ? 1 : 0

  metadata {
    name        = "${var.name}-grafana"
    namespace   = var.namespace
    labels      = merge(local.common_labels, { component = "grafana" })
    annotations = merge(
      var.ingress_annotations,
      {
        "kubernetes.io/ingress.class" = var.ingress_class
        "cert-manager.io/cluster-issuer" = var.tls_enabled ? "letsencrypt-prod" : ""
      }
    )
  }

  spec {
    dynamic "tls" {
      for_each = var.tls_enabled ? [1] : []
      content {
        hosts       = [var.ingress_host]
        secret_name = "${var.name}-grafana-tls"
      }
    }

    rule {
      host = var.ingress_host
      http {
        path {
          path      = "/"
          path_type = "Prefix"
          backend {
            service {
              name = kubernetes_service.grafana[0].metadata[0].name
              port {
                number = var.grafana_port
              }
            }
          }
        }
      }
    }
  }
}

# ConfigMap for Grafana dashboards (placeholder)
resource "kubernetes_config_map" "grafana_dashboards" {
  count = var.grafana_enabled ? 1 : 0

  metadata {
    name      = "${var.name}-grafana-dashboards"
    namespace = var.namespace
    labels    = merge(local.common_labels, { component = "grafana" })
  }

  data = {
    "dashboard-provider.yaml" = <<-EOT
apiVersion: 1

providers:
  - name: 'default'
    orgId: 1
    folder: ''
    type: file
    disableDeletion: false
    editable: true
    options:
      path: /etc/grafana/provisioning/dashboards
EOT
  }
}

