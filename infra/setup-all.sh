#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Master setup script for the devops-learning local environment.
# Runs in order:
#   1. Create Kind cluster
#   2. Install ingress-nginx
#   3. Install ArgoCD
#   4. Install Prometheus + Grafana (kube-prometheus-stack)
#   5. Install Loki
#   6. Install Vault
#   7. Create app namespace and apply ArgoCD Application
#   8. Apply Jenkins secrets (reminder — must be filled in before running)
#   9. Install Jenkins
#
# Prerequisites:
#   - kind, kubectl, helm, curl, jq installed on the host
#   - Docker running
#   - Fill in GHCR_TOKEN and GITOPS_TOKEN in infra/jenkins/jenkins-secrets.yaml
#     before running this script (Step 8 will warn if you have not done so)
# ---------------------------------------------------------------------------

# Resolve the repo root (parent of this script's directory)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Ingress-nginx version tested with Kind
INGRESS_NGINX_VERSION="v1.11.3"
INGRESS_NGINX_URL="https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-${INGRESS_NGINX_VERSION}/deploy/static/provider/kind/deploy.yaml"

echo "============================================================"
echo "  DevOps Learning - Local Cluster Setup"
echo "============================================================"
echo ""

# ── Step 1: Create Kind cluster ──────────────────────────────────
echo "[1/11] Creating Kind cluster from k8s/kind-config.yaml"

if kind get clusters 2>/dev/null | grep -q "^devops-learning$"; then
  echo "  Cluster 'devops-learning' already exists, skipping creation"
else
  kind create cluster --config "${REPO_ROOT}/k8s/kind-config.yaml"
  echo "  Cluster created"
fi

# Ensure kubectl context is pointing at the new cluster
kubectl cluster-info --context kind-devops-learning

# ── Step 2: Install ingress-nginx ────────────────────────────────
echo ""
echo "[2/11] Installing ingress-nginx (${INGRESS_NGINX_VERSION})"
kubectl apply -f "${INGRESS_NGINX_URL}"

# ── Step 3: Wait for ingress-nginx ───────────────────────────────
echo ""
echo "[3/11] Waiting for ingress-nginx controller to be ready (timeout: 3m)"
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=180s

# ── Step 4: Install ArgoCD ───────────────────────────────────────
echo ""
echo "[4/11] Installing ArgoCD"
bash "${SCRIPT_DIR}/argocd/install.sh"

# ── Step 5: Install Prometheus + Grafana ─────────────────────────
echo ""
echo "[5/11] Installing kube-prometheus-stack (Prometheus + Grafana)"
bash "${SCRIPT_DIR}/prometheus/install.sh"

# ── Step 6: Install Loki ─────────────────────────────────────────
echo ""
echo "[6/11] Installing Loki + Promtail"
bash "${SCRIPT_DIR}/loki/install.sh"

# ── Step 7: Install Vault ────────────────────────────────────────
echo ""
echo "[7/11] Installing Vault"
bash "${SCRIPT_DIR}/vault/install.sh"

# ── Step 8: Create app namespace ─────────────────────────────────
echo ""
echo "[8/11] Creating app namespace: devops-learning"
kubectl create namespace devops-learning --dry-run=client -o yaml | kubectl apply -f -

# ── Step 9: Apply ArgoCD Application ─────────────────────────────
echo ""
echo "[9/11] Applying ArgoCD Application manifest"
kubectl apply -f "${SCRIPT_DIR}/argocd/application.yaml"

# ── Step 10: Apply Jenkins secrets (reminder) ────────────────────
echo ""
echo "[10/11] Applying Jenkins secrets"
echo "  REMINDER: Make sure you have replaced the placeholder tokens in"
echo "  infra/jenkins/jenkins-secrets.yaml before continuing."
echo "  (GHCR_TOKEN and GITOPS_TOKEN must contain real values)"
kubectl apply -f "${SCRIPT_DIR}/jenkins/jenkins-secrets.yaml"

# ── Step 11: Install Jenkins ─────────────────────────────────────
echo ""
echo "[11/11] Installing Jenkins"
bash "${SCRIPT_DIR}/jenkins/install.sh"

# ── Summary ───────────────────────────────────────────────────────
echo ""
echo "============================================================"
echo "  Setup Complete! Local Cluster is Ready."
echo "============================================================"
echo ""
echo "  ENDPOINTS (after port-forwarding)"
echo ""
echo "  ArgoCD UI:"
echo "    kubectl port-forward svc/argocd-server -n argocd 8080:80"
echo "    URL:      http://localhost:8080"
echo "    Username: admin"
echo "    Password: kubectl get secret argocd-initial-admin-secret -n argocd \\"
echo "                -o jsonpath='{.data.password}' | base64 -d && echo"
echo ""
echo "  Grafana:"
echo "    kubectl port-forward svc/kube-prometheus-stack-grafana -n monitoring 3000:80"
echo "    URL:      http://localhost:3000"
echo "    Username: admin / Password: admin"
echo ""
echo "  Prometheus:"
echo "    kubectl port-forward svc/kube-prometheus-stack-prometheus -n monitoring 9090:9090"
echo "    URL:      http://localhost:9090"
echo ""
echo "  Vault:"
echo "    kubectl port-forward svc/vault -n vault 8200:8200"
echo "    URL:      http://localhost:8200"
echo "    Token:    root"
echo ""
echo "  Jenkins:"
echo "    kubectl port-forward -n jenkins svc/jenkins 8082:8080"
echo "    URL:      http://localhost:8082"
echo "    Password: kubectl exec -n jenkins jenkins-0 -- cat /run/secrets/additional/chart-admin-password"
echo "    Ingress:  http://jenkins.local  (requires /etc/hosts entry)"
echo ""
echo "  Import Grafana dashboards:"
echo "    # (after port-forwarding Grafana to localhost:3000)"
echo "    bash infra/grafana/import-dashboards.sh"
echo ""
echo "  Add to /etc/hosts for Ingress access:"
echo "    127.0.0.1  argocd.local grafana.local prometheus.local vault.local jenkins.local"
echo ""
echo "  Cluster cleanup:"
echo "    kind delete cluster --name devops-learning"
echo "============================================================"
