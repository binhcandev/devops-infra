#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# Configure Vault after installation:
#   1. Enable Kubernetes auth method
#   2. Create KV secret for the devops-app
#   3. Create a policy granting read access to the secret
#   4. Create a Kubernetes auth role binding the ServiceAccount to the policy
# ---------------------------------------------------------------------------

VAULT_NAMESPACE="vault"
VAULT_POD="vault-0"
APP_NAMESPACE="devops-learning"
APP_SERVICE_ACCOUNT="devops-app"

# All vault commands run inside the vault-0 pod via kubectl exec.
# This avoids needing the vault CLI or network access from the host.
vault_exec() {
  kubectl exec -n "${VAULT_NAMESPACE}" "${VAULT_POD}" -- \
    env VAULT_TOKEN=root VAULT_ADDR=http://127.0.0.1:8200 \
    vault "$@"
}

echo "[1/6] Verifying Vault is running and accessible"
vault_exec status | grep -E "Sealed|Dev Mode"

echo "[2/6] Enabling Kubernetes auth method"
# Ignore error if auth method is already enabled (idempotent re-runs)
vault_exec auth enable kubernetes 2>/dev/null || echo "  Kubernetes auth already enabled"

echo "[3/6] Configuring Kubernetes auth with in-cluster service account"
# Vault reads the K8s API server address and the mounted service account token
# to verify tokens presented by pods during authentication.
vault_exec write auth/kubernetes/config \
  kubernetes_host="https://kubernetes.default.svc:443" \
  kubernetes_ca_cert=@/var/run/secrets/kubernetes.io/serviceaccount/ca.crt \
  token_reviewer_jwt=@/var/run/secrets/kubernetes.io/serviceaccount/token

echo "[4/6] Creating KV secret at secret/devops-app"
# Enable KV v2 secrets engine if not already enabled (dev mode has kv v1 at secret/)
vault_exec secrets enable -path=secret kv-v2 2>/dev/null || echo "  KV secrets engine already enabled"

vault_exec kv put secret/devops-app \
  SECRET_MESSAGE="Hello from Vault!" \
  DB_PASSWORD="local-dev-password" \
  APP_ENV="local"

echo "[5/6] Creating policy: devops-app-policy"
# Policy grants read-only access to the devops-app secrets path
vault_exec policy write devops-app-policy - <<'EOF'
# Allow the devops-app to read its own secrets
path "secret/data/devops-app" {
  capabilities = ["read"]
}

# Allow reading metadata (useful for Spring Cloud Vault health checks)
path "secret/metadata/devops-app" {
  capabilities = ["read"]
}
EOF

echo "[6/6] Creating Kubernetes auth role: devops-app"
# Binds the devops-app ServiceAccount in devops-learning namespace to the policy.
# Tokens issued via this role expire after 24h and are automatically renewed.
vault_exec write auth/kubernetes/role/devops-app \
  bound_service_account_names="${APP_SERVICE_ACCOUNT}" \
  bound_service_account_namespaces="${APP_NAMESPACE}" \
  policies=devops-app-policy \
  ttl=24h

echo ""
echo "================================================================"
echo "  Vault Configuration Complete"
echo "================================================================"
echo ""
echo "  Verify secret was stored:"
echo "    kubectl exec -n vault vault-0 -- \\"
echo "      env VAULT_TOKEN=root VAULT_ADDR=http://127.0.0.1:8200 \\"
echo "      vault kv get secret/devops-app"
echo ""
echo "  Port-forward to access Vault UI:"
echo "    kubectl port-forward svc/vault -n vault 8200:8200"
echo "    Then open: http://localhost:8200 (Token: root)"
echo ""
echo "  Spring Cloud Vault config (application.yml):"
echo "    spring.cloud.vault:"
echo "      uri: http://vault.vault.svc.cluster.local:8200"
echo "      token: root        # or use kubernetes auth"
echo "      kv.backend: secret"
echo "      kv.default-context: devops-app"
echo "================================================================"
