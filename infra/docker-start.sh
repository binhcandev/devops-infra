#!/bin/bash
set -euo pipefail

# Load env
if [ ! -f .env ]; then
  echo "ERROR: .env file not found. Copy .env.example to .env and fill in values."
  exit 1
fi
source .env

# Login to GHCR
echo "Logging in to GHCR..."
echo "$GHCR_TOKEN" | docker login ghcr.io -u "$GHCR_USERNAME" --password-stdin

# Pull latest images
echo "Pulling latest images..."
docker compose pull

# Start stack
echo "Starting stack..."
docker compose up -d

echo ""
echo "Stack is running!"
echo "  App:        http://localhost:8080/health"
echo "  Prometheus: http://localhost:9090"
echo "  Grafana:    http://localhost:3000  (admin / admin)"
echo ""
echo "Watchtower will auto-deploy new images every 30 seconds."
