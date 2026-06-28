#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Install kube-prometheus-stack into the monitoring namespace.
# Pinned to chart version 65.x for reproducibility.
# ---------------------------------------------------------------------------

CHART_VERSION="65.8.1"
RELEASE_NAME="kube-prometheus-stack"
NAMESPACE="monitoring"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "[1/4] Adding prometheus-community Helm repo"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

echo "[2/4] Creating namespace: ${NAMESPACE}"
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

echo "[3/4] Installing/upgrading ${RELEASE_NAME} (chart v${CHART_VERSION})"
helm upgrade --install "${RELEASE_NAME}" prometheus-community/kube-prometheus-stack \
  --namespace "${NAMESPACE}" \
  --version "${CHART_VERSION}" \
  --values "${SCRIPT_DIR}/values.yaml" \
  --timeout 5m \
  --wait

echo "[4/4] Applying ServiceMonitor for devops-learning app"
kubectl apply -f "${SCRIPT_DIR}/servicemonitor.yaml"

echo ""
echo "================================================================"
echo "  Grafana Access"
echo "================================================================"
echo ""
echo "  Port-forward to access Grafana:"
echo "    kubectl port-forward svc/kube-prometheus-stack-grafana -n monitoring 3000:80"
echo ""
echo "  Then open: http://localhost:3000"
echo "  Username: admin"
echo "  Password: admin"
echo ""
echo "  Prometheus port-forward:"
echo "    kubectl port-forward svc/kube-prometheus-stack-prometheus -n monitoring 9090:9090"
echo "================================================================"
