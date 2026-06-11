data "kubernetes_service" "proxy_public" {
  metadata {
    name      = "proxy-public"
    namespace = var.jupyterhub_namespace
  }
  depends_on = [helm_release.jupyterhub]
}

data "kubernetes_nodes" "cluster" {}

locals {
  node_port = try(
    tostring(data.kubernetes_service.proxy_public.spec[0].port[0].node_port),
    ""
  )

  # First worker node's InternalIP — any node works as the NPM upstream backend
  worker_ips = flatten([
    for node in data.kubernetes_nodes.cluster.nodes : [
      for addr in node.status[0].addresses :
      addr.address
      if addr.type == "InternalIP"
      && !contains(keys(node.metadata[0].labels), "node-role.kubernetes.io/control-plane")
    ]
  ])
  worker_ip    = length(local.worker_ips) > 0 ? local.worker_ips[0] : ""
  npm_upstream = (local.worker_ip != "" && local.node_port != "") ? "http://${local.worker_ip}:${local.node_port}" : ""
}

output "jupyterhub_nodeport" {
  description = "NodePort for proxy-public — the upstream port to configure in NPM"
  value       = local.node_port != "" ? local.node_port : "not yet assigned"
}

output "npm_upstream" {
  description = "Upstream backend to set in NPM (any worker node works)"
  value       = local.npm_upstream != "" ? local.npm_upstream : "run: terraform apply first"
}

output "jupyterhub_url" {
  description = "JupyterHub URL once NPM proxy host + PiHole DNS are configured"
  value       = "https://${var.jupyterhub_hostname}"
}

output "jupyterhub_namespace" {
  description = "Kubernetes namespace"
  value       = var.jupyterhub_namespace
}

output "jupyterhub_release_name" {
  description = "Helm release name"
  value       = helm_release.jupyterhub.name
}

output "jupyterhub_chart_version" {
  description = "Deployed chart version"
  value       = helm_release.jupyterhub.version
}

output "login_hint" {
  description = "PoC credentials (DummyAuthenticator)"
  value       = "Username: <anything>  |  Password: poc-password"
}
