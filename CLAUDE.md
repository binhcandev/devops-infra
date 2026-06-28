# DevOps Learning Project

A local DevOps playground to learn modern CI/CD, GitOps, observability, and secret management practices.

## Goal

Understand the complete deployment workflow:

```text
Spring Boot
→ Docker
→ GitHub Actions
→ Helm
→ GitOps Repository
→ ArgoCD
→ Kind Kubernetes
→ Prometheus
→ Grafana
→ Loki
→ Vault
```

Everything should run locally using Kind.

## Scope

Implement:

* Java 21 + Spring Boot sample application
* `/health` endpoint
* Dockerfile
* Helm chart
* GitHub Actions pipeline
* Kind cluster
* ArgoCD
* GitOps repository
* Prometheus
* Grafana
* Loki
* Vault

CI/CD flow:

```text
Push Code
→ Build Jar
→ Build Docker Image
→ Push GHCR
→ Update GitOps Repository
→ ArgoCD Sync
→ Deploy to Kind
```

Observability:

* Prometheus scrapes application metrics
* Grafana dashboards for JVM and application metrics
* Loki aggregates application logs

Secrets:

* Vault deployed locally
* Application retrieves secrets from Vault

## Out of Scope

Do NOT implement:

* Istio
* Argo Rollouts
* Kyverno
* Terraform
* OpenTelemetry
* AI integrations
* Multi-cluster setup

Keep the implementation minimal, reproducible, and focused on learning DevOps fundamentals end-to-end.
