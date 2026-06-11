variable "kubeconfig_path" {
  description = "Path to your local kubeconfig file"
  type        = string
  default     = "~/.kube/config"
}

variable "kubeconfig_context" {
  description = "The kubeconfig context to use (leave empty to use current context)"
  type        = string
  default     = ""
}

variable "jupyterhub_namespace" {
  description = "Kubernetes namespace to deploy JupyterHub into"
  type        = string
  default     = "jupyterhub"
}

variable "jupyterhub_release_name" {
  description = "Helm release name"
  type        = string
  default     = "jupyterhub"
}

variable "jupyterhub_hostname" {
  description = "Hostname for JupyterHub — should match your ingress / reverse-proxy host"
  type        = string
  default     = "jupyterhub.example.com"
}

variable "dummy_password" {
  description = "Password for DummyAuthenticator (PoC only — replace with real auth before any shared use)"
  type        = string
  sensitive   = true
  default     = "poc-password"
}

variable "helm_timeout" {
  description = "Seconds Terraform waits for the Helm release to become ready"
  type        = number
  default     = 900
}
