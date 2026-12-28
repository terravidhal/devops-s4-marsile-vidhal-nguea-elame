terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
  }
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "minikube"
}

variable "namespace_name" {
  type    = string
  default = "iac-demo"
}

resource "kubernetes_namespace_v1" "demo" {
  metadata {
    name = var.namespace_name
    labels = {
      managed-by = "terraform"
      formation  = "devops"
    }
  }
}

output "namespace_created" {
  value = kubernetes_namespace_v1.demo.metadata[0].name
}
