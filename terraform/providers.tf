terraform {
  required_version = ">= 1.6"

  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = "~> 0.4"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.12"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.24"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }

  # Local backend — no cloud needed
  backend "local" {
    path = "terraform.tfstate"
  }
}

provider "kind" {}

provider "kubernetes" {
  config_path = kind_cluster.streambox.kubeconfig_path
}

provider "helm" {
  kubernetes {
    config_path = kind_cluster.streambox.kubeconfig_path
  }
}
