output "cluster_name" {
  value = kind_cluster.streambox.name
}

output "kubeconfig_path" {
  value = kind_cluster.streambox.kubeconfig_path
}

output "cluster_endpoint" {
  value = kind_cluster.streambox.endpoint
}

output "app_url_dev" {
  value = "http://localhost:8080 (add streambox.dev.local to /etc/hosts -> 127.0.0.1)"
}

output "grafana_url" {
  value = "kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3001:80"
}
