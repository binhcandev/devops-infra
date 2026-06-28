#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Install loki-stack into the monitoring namespace.
# Grafana is NOT installed here — it is already installed by kube-prometheus-stack.
# Pinned to chart version 2.10.2 for reproducibility.
# ---------------------------------------------------------------------------

CHART_VERSION="2.10.2"
RELEASE_NAME="loki"
NAMESPACE="monitoring"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "[1/4] Adding grafana Helm repo"
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

echo "[2/4] Installing/upgrading loki-stack (chart v${CHART_VERSION})"
# Namespace already created by prometheus install.sh; use dry-run apply to be safe
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

helm upgrade --install "${RELEASE_NAME}" grafana/loki-stack \
  --namespace "${NAMESPACE}" \
  --version "${CHART_VERSION}" \
  --values "${SCRIPT_DIR}/values.yaml" \
  --timeout 5m \
  --wait

echo "[3/4] Waiting for loki pod to be ready"
kubectl rollout status statefulset/loki -n "${NAMESPACE}" --timeout=120s

echo "[4/4] Loki installed successfully"
echo ""
echo "================================================================"
echo "  Loki Datasource for Grafana"
echo "================================================================"
echo ""
echo "  Loki is accessible inside the cluster at:"
echo "    http://loki:3100"
echo ""
echo "  Add Loki datasource in Grafana:"
echo "    URL: http://loki:3100"
echo "    Type: Loki"
echo ""
echo "  Note: If using the Grafana UI, go to:"
echo "    Configuration → Data Sources → Add data source → Loki"
echo "    URL: http://loki.monitoring.svc.cluster.local:3100"
echo "================================================================"
