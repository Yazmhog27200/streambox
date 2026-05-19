# ── Kind Cluster ──────────────────────────────────────────────────────────────

resource "kind_cluster" "streambox" {
  name           = var.cluster_name
  wait_for_ready = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role  = "control-plane"
      image = var.k8s_version

      # Expose ports for Ingress
      extra_port_mappings {
        container_port = 80
        host_port      = 8080
      }
      extra_port_mappings {
        container_port = 443
        host_port      = 8443
      }

      # Mark control-plane for ingress
      kubeadm_config_patches = [
        "kind: InitConfiguration\nnodeRegistration:\n  kubeletExtraArgs:\n    node-labels: \"ingress-ready=true\"\n"
      ]
    }

    dynamic "node" {
      for_each = range(var.worker_nodes)
      content {
        role  = "worker"
        image = var.k8s_version
      }
    }
  }
}

# ── Namespaces ─────────────────────────────────────────────────────────────────

resource "kubernetes_namespace" "namespaces" {
  for_each = toset(["dev", "prod", "monitoring"])

  metadata {
    name = each.key
    labels = {
      "app.kubernetes.io/managed-by" = "terraform"
      env                            = each.key
    }
  }

  depends_on = [kind_cluster.streambox]
}

# ── NGINX Ingress Controller ───────────────────────────────────────────────────

resource "helm_release" "nginx_ingress" {
  name             = "ingress-nginx"
  repository       = "https://kubernetes.github.io/ingress-nginx"
  chart            = "ingress-nginx"
  version          = "4.9.0"
  namespace        = "ingress-nginx"
  create_namespace = true

  set {
    name  = "controller.hostPort.enabled"
    value = "true"
  }
  set {
    name  = "controller.service.type"
    value = "NodePort"
  }
  set {
    name  = "controller.nodeSelector.ingress-ready"
    value = "true"
  }

  depends_on = [kind_cluster.streambox]
}

# ── Cert-Manager ──────────────────────────────────────────────────────────────

resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = "v1.13.3"
  namespace        = "cert-manager"
  create_namespace = true

  set {
    name  = "installCRDs"
    value = "true"
  }

  depends_on = [kind_cluster.streambox]
}

# ── kube-prometheus-stack (Prometheus + Grafana + Alertmanager) ──────────────

resource "helm_release" "kube_prometheus" {
  name             = "kube-prometheus-stack"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = "56.6.2"
  namespace        = "monitoring"
  create_namespace = false

  set {
    name  = "grafana.adminPassword"
    value = var.grafana_password
  }
  set {
    name  = "grafana.service.type"
    value = "ClusterIP"
  }
  set {
    name  = "prometheus.prometheusSpec.retention"
    value = "15d"
  }

  depends_on = [kubernetes_namespace.namespaces]
}

# ── Loki Stack (Loki + Promtail) ──────────────────────────────────────────────

resource "helm_release" "loki_stack" {
  name             = "loki-stack"
  repository       = "https://grafana.github.io/helm-charts"
  chart            = "loki-stack"
  version          = "2.10.2"
  namespace        = "monitoring"
  create_namespace = false

  set {
    name  = "grafana.enabled"
    value = "false"
  }
  set {
    name  = "promtail.enabled"
    value = "true"
  }

  depends_on = [kubernetes_namespace.namespaces]
}
