#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Install ArgoCD into the local Kind cluster.
# Uses the official stable manifest from the ArgoCD GitHub releases.
# ---------------------------------------------------------------------------

ARGOCD_VERSION="v2.12.6"
ARGOCD_INSTALL_URL="https://raw.githubusercontent.com/argoproj/argo-cd/${ARGOCD_VERSION}/manifests/install.yaml"

echo "[1/5] Creating namespace: argocd"
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

echo "[2/5] Applying ArgoCD install manifest (${ARGOCD_VERSION})"
kubectl apply -n argocd -f "${ARGOCD_INSTALL_URL}"

echo "[3/5] Patching argocd-cmd-params-cm to enable insecure mode (no TLS)"
# Apply ConfigMap patch so the UI is reachable without HTTPS in local Kind
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
kubectl patch configmap argocd-cmd-params-cm \
  -n argocd \
  --patch-file "${SCRIPT_DIR}/argocd-cm-patch.yaml" \
  2>/dev/null || \
kubectl create configmap argocd-cmd-params-cm \
  -n argocd \
  --from-literal=server.insecure="true" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "[4/5] Waiting for argocd-server deployment to be ready (timeout: 3m)"
kubectl rollout status deployment/argocd-server -n argocd --timeout=180s

echo "[5/5] ArgoCD installed successfully"
echo ""
echo "================================================================"
echo "  ArgoCD Access"
echo "================================================================"
echo ""
echo "  Get initial admin password:"
echo "    kubectl get secret argocd-initial-admin-secret -n argocd \\"
echo "      -o jsonpath='{.data.password}' | base64 -d && echo"
echo ""
echo "  Port-forward to access the UI:"
echo "    kubectl port-forward svc/argocd-server -n argocd 8080:80"
echo ""
echo "  Then open: http://localhost:8080"
echo "  Username: admin"
echo "================================================================"
