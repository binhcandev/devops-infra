#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Import Grafana dashboards via the HTTP API.
# Assumes Grafana is accessible at localhost:3000.
# Run after port-forwarding:
#   kubectl port-forward svc/kube-prometheus-stack-grafana -n monitoring 3000:80
# ---------------------------------------------------------------------------

GRAFANA_URL="${GRAFANA_URL:-http://localhost:3000}"
GRAFANA_USER="${GRAFANA_USER:-admin}"
GRAFANA_PASSWORD="${GRAFANA_PASSWORD:-admin}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DASHBOARDS_DIR="${SCRIPT_DIR}/dashboards"

# Helper: import a single dashboard JSON file
import_dashboard() {
  local dashboard_file="$1"
  local dashboard_name
  dashboard_name="$(basename "${dashboard_file}")"

  echo "  Importing: ${dashboard_name}"

  # Grafana import API expects the dashboard JSON wrapped in a payload object.
  # folderId: 0 means General folder. overwrite: true replaces existing dashboards.
  local payload
  payload=$(jq -n \
    --argjson dashboard "$(cat "${dashboard_file}")" \
    '{
      dashboard: $dashboard,
      folderId: 0,
      overwrite: true
    }')

  local response
  response=$(curl -s -w "\n%{http_code}" \
    -X POST \
    -H "Content-Type: application/json" \
    -u "${GRAFANA_USER}:${GRAFANA_PASSWORD}" \
    -d "${payload}" \
    "${GRAFANA_URL}/api/dashboards/import")

  local http_code
  http_code=$(echo "${response}" | tail -n1)
  local body
  body=$(echo "${response}" | head -n-1)

  if [[ "${http_code}" == "200" ]]; then
    echo "    OK: $(echo "${body}" | jq -r '.title // "imported"')"
  else
    echo "    ERROR (HTTP ${http_code}): ${body}"
    return 1
  fi
}

echo "[1/3] Checking Grafana availability at ${GRAFANA_URL}"
# Wait up to 30 seconds for Grafana to be reachable
for i in $(seq 1 6); do
  if curl -s -o /dev/null -w "%{http_code}" -u "${GRAFANA_USER}:${GRAFANA_PASSWORD}" \
      "${GRAFANA_URL}/api/health" | grep -q "200"; then
    echo "  Grafana is ready"
    break
  fi
  echo "  Waiting for Grafana... (${i}/6)"
  sleep 5
done

echo "[2/3] Importing dashboards from ${DASHBOARDS_DIR}"

import_dashboard "${DASHBOARDS_DIR}/jvm-dashboard.json"
import_dashboard "${DASHBOARDS_DIR}/logs-dashboard.json"

echo "[3/3] All dashboards imported successfully"
echo ""
echo "================================================================"
echo "  Open Grafana to view dashboards:"
echo "    ${GRAFANA_URL}/dashboards"
echo ""
echo "  JVM Metrics:       ${GRAFANA_URL}/d/devops-jvm-metrics"
echo "  Application Logs:  ${GRAFANA_URL}/d/devops-app-logs"
echo "================================================================"
