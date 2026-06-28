#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Install Jenkins on the Kind cluster (namespace: jenkins).
#
# Prerequisites:
#   - Kind cluster 'devops-learning' must be running
#   - kubectl context must point at kind-devops-learning
#   - helm installed
#   - infra/jenkins/jenkins-secrets.yaml applied BEFORE running this script:
#       kubectl apply -f infra/jenkins/jenkins-secrets.yaml
# ---------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "============================================================"
echo "  Installing Jenkins on Kind cluster"
echo "============================================================"

# ── Step 1: Add Jenkins Helm repo ────────────────────────────────
echo ""
echo "[1/5] Adding Jenkins Helm repository"
helm repo add jenkins https://charts.jenkins.io
helm repo update

# ── Step 2: Create namespace ─────────────────────────────────────
echo ""
echo "[2/5] Creating namespace: jenkins"
kubectl create namespace jenkins --dry-run=client -o yaml | kubectl apply -f -

# ── Step 3: Apply RBAC ───────────────────────────────────────────
echo ""
echo "[3/5] Applying Jenkins RBAC (ClusterRole + ClusterRoleBinding)"
kubectl apply -f "${SCRIPT_DIR}/rbac.yaml"

# ── Step 4: Install Jenkins via Helm ─────────────────────────────
echo ""
echo "[4/5] Installing Jenkins (chart version 5.7.19)"
helm upgrade --install jenkins jenkins/jenkins \
  --namespace jenkins \
  --version 5.7.19 \
  -f "${SCRIPT_DIR}/values.yaml" \
  --wait \
  --timeout 10m

# ── Step 5: Wait for Jenkins pod ─────────────────────────────────
echo ""
echo "[5/5] Waiting for Jenkins StatefulSet to be ready"
kubectl rollout status statefulset/jenkins -n jenkins --timeout=10m

# ── Summary ───────────────────────────────────────────────────────
echo ""
echo "============================================================"
echo "  Jenkins is Ready!"
echo "============================================================"
echo ""
echo "  Admin password:"
echo "    kubectl exec -n jenkins jenkins-0 -- cat /run/secrets/additional/chart-admin-password"
echo ""
echo "  Access Jenkins UI (port-forward):"
echo "    kubectl port-forward -n jenkins svc/jenkins 8082:8080"
echo "    URL: http://localhost:8082"
echo ""
echo "  Or via Ingress (requires /etc/hosts entry):"
echo "    echo '127.0.0.1  jenkins.local' | sudo tee -a /etc/hosts"
echo "    URL: http://jenkins.local"
echo "============================================================"
