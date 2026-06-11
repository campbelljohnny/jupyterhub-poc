# JupyterHub — Terraform + Helm Deployment

A self-contained JupyterHub deployment built for portability. Designed to work on a local k3s cluster for development.

**Design goals:**
- Ingress-agnostic — ClusterIP default with commented options for nginx, ALB, Traefik, Istio
- Auth-agnostic — DummyAuthenticator for PoC; commented stanzas for OIDC, GitHub OAuth, LDAP
- Air-gap friendly — upstream Helm chart vendored in `helm/jupyterhub/charts/`
- Single config surface — all JupyterHub tuning lives in the values files, not Terraform

---

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.4
- [Helm](https://helm.sh/docs/intro/install/) >= 3.x
- [kubectl](https://kubernetes.io/docs/tasks/tools/) configured against your target cluster

---

## Quick Start (local / dev)

```bash
git clone https://github.com/campbelljohnny/jupyterhub-poc.git
cd jupyterhub-poc

# 1. Create your local config (gitignored)
cp terraform.tfvars.example terraform.tfvars
#    Edit terraform.tfvars — set jupyterhub_hostname and dummy_password

# 2. Deploy
terraform init
terraform apply -auto-approve
```

`terraform output` will show the NodePort and NPM upstream once the deploy completes.

### Local cluster notes (k3s)

k3s ships Traefik via ServiceLB which occupies ports 80/443 on all nodes, so `LoadBalancer` services never get an external IP. `values-dev.yaml` overrides the proxy service to `NodePort` to work around this.

The recommended local access pattern is:
```
Browser → PiHole DNS → NPM (reverse proxy + TLS) → <node-ip>:<nodeport>
```
Enable **WebSockets** on the NPM proxy host — JupyterLab's kernel comms require it.

---

## Configuration

### Terraform variables (`terraform.tfvars`)

| Variable | Required | Default | Description |
|---|---|---|---|
| `jupyterhub_hostname` | Yes | `jupyterhub.example.com` | Hostname used in the URL output |
| `dummy_password` | Yes | `poc-password` | DummyAuthenticator password (PoC only) |
| `kubeconfig_path` | No | `~/.kube/config` | Path to your kubeconfig |
| `kubeconfig_context` | No | current context | Kubeconfig context to use |
| `helm_timeout` | No | `900` | Seconds Terraform waits for the release to become ready |

### Helm values

| File | Purpose |
|---|---|
| `helm/jupyterhub/values.yaml` | Base defaults — ingress-agnostic, auth-agnostic |
| `helm/jupyterhub/values-dev.yaml` | Local k3s overrides (NodePort) |
| `helm/jupyterhub/values-eks.yaml` | EKS customer template — fill in and stack on top |

Values files are layered left-to-right; later files win. To add an environment, create `values-<env>.yaml` and add it to the `values` list in `main.tf`.

---

## Deploying to EKS

1. Configure your AWS provider and kubeconfig context in `terraform.tfvars`
2. Copy and fill in `helm/jupyterhub/values-eks.yaml`:
   - Uncomment your ingress controller block (nginx or ALB)
   - Uncomment your auth provider block (OIDC, GitHub OAuth, or LDAP)
   - Uncomment your storage block (EBS gp3 or EFS)
   - Set your ECR image if operating air-gapped
3. Replace `values-dev.yaml` with `values-eks.yaml` in the `values` list in `main.tf`
4. `terraform init && terraform apply`

> **Note:** Replace `DummyAuthenticator` with a real authenticator before any shared or production use.

---

## TLS termination

TLS is always terminated **outside** the JupyterHub proxy pod (`proxy.https.enabled: false` in all values files). Where that happens depends on your environment:

| Environment | Approach |
|---|---|
| Local k3s | External reverse proxy (e.g. NPM) handles TLS — enable WebSockets on the proxy host |
| EKS + nginx | cert-manager `ClusterIssuer` + ingress `tls:` stanza — cert-manager provisions and renews the cert automatically |
| EKS + ALB | ACM certificate ARN in the ALB ingress annotation — AWS manages the cert |

For nginx + cert-manager, install cert-manager and create a `ClusterIssuer` before deploying:

```bash
helm repo add jetstack https://charts.jetstack.io
helm install cert-manager jetstack/cert-manager \
  --namespace cert-manager --create-namespace \
  --set crds.enabled=true
```

Then uncomment the nginx ingress block in your values file — the `cert-manager.io/cluster-issuer` annotation handles everything from there.

---

## Upgrading the upstream chart

The upstream JupyterHub chart is vendored in `helm/jupyterhub/charts/`. To upgrade:

```bash
# 1. Update the version in helm/jupyterhub/Chart.yaml
# 2. Re-vendor
helm dep update helm/jupyterhub

# 3. Commit the new .tgz
git add helm/jupyterhub/
git commit -m "chore: bump jupyterhub chart to x.y.z"
```

---

## Project structure

```
jupyterhub/
├── helm/jupyterhub/
│   ├── Chart.yaml              # wrapper chart — pins upstream version
│   ├── Chart.lock
│   ├── charts/
│   │   └── jupyterhub-4.3.2.tgz  # vendored upstream chart
│   ├── values.yaml             # base: ingress-agnostic, auth-agnostic defaults
│   ├── values-dev.yaml         # local k3s overrides
│   └── values-eks.yaml         # EKS customer template
├── main.tf                     # providers, namespace, helm_release
├── variables.tf
├── outputs.tf                  # nodeport, npm upstream, url
├── terraform.tfvars.example    # copy → terraform.tfvars and fill in
└── .gitignore
```
