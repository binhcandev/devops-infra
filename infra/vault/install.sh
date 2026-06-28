#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Install HashiCorp Vault in dev mode into the vault namespace.
# Dev mode means Vault starts pre-initialized and pre-unsealed.
# Pinned to chart version 0.28.1 for reproducibility.
# ---------------------------------------------------------------------------

CHART_VERSION="0.28.1"
RELEASE_NAME="vault"
NAMESPACE="vault"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "[1/5] Adding hashicorp Helm repo"
helm repo add hashicorp https://helm.releases.hashicorp.com
helm repo update

echo "[2/5] Creating namespace: ${NAMESPACE}"
kubectl create namespace "${NAMESPACE}" --dry-run=client -o yaml | kubectl apply -f -

echo "[3/5] Installing/upgrading Vault (chart v${CHART_VERSION})"
helm upgrade --install "${RELEASE_NAME}" hashicorp/vault \
  --namespace "${NAMESPACE}" \
  --version "${CHART_VERSION}" \
  --values "${SCRIPT_DIR}/values.yaml" \
  --timeout 5m \
  --wait

echo "[4/5] Waiting for vault-0 pod to be ready"
kubectl wait pod vault-0 \
  -n "${NAMESPACE}" \
  --for=condition=Ready \
  --timeout=120s

echo "[5/5] Running Vault initialization script"
bash "${SCRIPT_DIR}/init.sh"
