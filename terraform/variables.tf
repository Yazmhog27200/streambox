variable "cluster_name" {
  description = "Kind cluster name"
  type        = string
  default     = "streambox"
}

variable "k8s_version" {
  description = "Kubernetes version image for Kind"
  type        = string
  default     = "kindest/node:v1.29.0"
}

variable "worker_nodes" {
  description = "Number of worker nodes"
  type        = number
  default     = 2
}

variable "grafana_password" {
  description = "Grafana admin password"
  type        = string
  default     = "admin"
  sensitive   = true
}
