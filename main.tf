terraform {
  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.13"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
  }
}

provider "kubernetes" {
  config_path    = var.kubeconfig_path
  config_context = var.kubeconfig_context != "" ? var.kubeconfig_context : null
}

provider "helm" {
  kubernetes {
    config_path    = var.kubeconfig_path
    config_context = var.kubeconfig_context != "" ? var.kubeconfig_context : null
  }
}

resource "kubernetes_namespace" "jupyterhub" {
  metadata {
    name = var.jupyterhub_namespace
    labels = {
      "app.kubernetes.io/managed-by" = "terraform"
      "env"                          = "poc"
    }
  }
}

resource "helm_release" "jupyterhub" {
  name             = var.jupyterhub_release_name
  chart            = "${path.module}/helm/jupyterhub"
  namespace        = kubernetes_namespace.jupyterhub.metadata[0].name
  create_namespace = false
  wait             = true
  timeout          = var.helm_timeout
  atomic           = true
  cleanup_on_fail  = true

  values = [
    file("${path.module}/helm/jupyterhub/values.yaml"),
    file("${path.module}/helm/jupyterhub/values-dev.yaml"),
  ]

  set_sensitive {
    name  = "jupyterhub.hub.config.DummyAuthenticator.password"
    value = var.dummy_password
  }

  depends_on = [kubernetes_namespace.jupyterhub]
}
