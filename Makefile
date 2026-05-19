.PHONY: help dev build up down logs clean cluster-up cluster-down deploy-dev deploy-prod monitoring lint scan

GITHUB_USER ?= $(shell git config user.name | tr ' ' '-' | tr '[:upper:]' '[:lower:]')

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

# ── Local Development (Docker Compose) ────────────────────────────────────────

dev: ## Start in dev mode (hot-reload)
	docker compose -f docker-compose.yml -f docker-compose.dev.yml up --build

up: ## Start all services (prod mode)
	docker compose up -d --build

down: ## Stop all services
	docker compose down

logs: ## Follow logs
	docker compose logs -f

restart: ## Restart services
	docker compose restart

db-shell: ## Open PostgreSQL shell
	docker compose exec postgres psql -U streambox

# ── Kubernetes (Kind) ─────────────────────────────────────────────────────────

cluster-up: ## Create Kind cluster + install Nginx/Cert-Manager/Monitoring via Terraform
	cd terraform && terraform init && terraform apply -auto-approve

cluster-down: ## Destroy Kind cluster
	cd terraform && terraform destroy -auto-approve

cluster-status: ## Show Kind cluster status
	kind get clusters
	kubectl get nodes
	kubectl get pods -A

deploy-dev: ## Deploy app to dev namespace
	ansible-playbook ansible/playbooks/deploy-app.yml -e "target_env=dev" -e "github_user=$(GITHUB_USER)"

deploy-prod: ## Deploy app to prod namespace
	ansible-playbook ansible/playbooks/deploy-app.yml -e "target_env=prod" -e "github_user=$(GITHUB_USER)"

# ── Monitoring ────────────────────────────────────────────────────────────────

monitoring-grafana: ## Port-forward Grafana to localhost:3001
	kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3001:80 &
	@echo "Grafana: http://localhost:3001 (admin/admin)"

monitoring-prometheus: ## Port-forward Prometheus to localhost:9090
	kubectl port-forward -n monitoring svc/kube-prometheus-stack-prometheus 9090:9090 &
	@echo "Prometheus: http://localhost:9090"

sonarqube-start: ## Start SonarQube via Ansible (Docker)
	ansible-playbook ansible/playbooks/setup-sonarqube.yml

sonar-scan: ## Run SonarQube analysis
	cd api && npm ci && npm test -- --coverage 2>/dev/null || true
	docker run --rm --network host \
	  -v $(PWD):/usr/src \
	  -e SONAR_TOKEN=$(SONAR_TOKEN) \
	  sonarsource/sonar-scanner-cli

# ── Security ──────────────────────────────────────────────────────────────────

lint: ## Lint all code
	cd api && npm run lint
	cd frontend && npm run lint

sca: ## SCA — npm audit
	cd api && npm audit --audit-level=moderate || true
	cd frontend && npm audit --audit-level=moderate || true

scan-images: ## Scan Docker images with Trivy
	trivy image --severity HIGH,CRITICAL streambox-api:local || true
	trivy image --severity HIGH,CRITICAL streambox-frontend:local || true

scan-iac: ## Scan Terraform with tfsec
	tfsec terraform/ || true

scan-secrets: ## Scan for secrets with Gitleaks
	gitleaks detect --source . --verbose || true

scan-all: lint sca scan-images scan-iac scan-secrets ## Run all security scans

# ── Build ─────────────────────────────────────────────────────────────────────

build-api: ## Build API Docker image
	docker build -t streambox-api:local ./api

build-frontend: ## Build Frontend Docker image
	docker build -t streambox-frontend:local ./frontend

build: build-api build-frontend ## Build all images

# ── Setup ─────────────────────────────────────────────────────────────────────

install-tools: ## Install prerequisites via Ansible (Linux only)
	ansible-playbook ansible/playbooks/setup-tools.yml

clean: ## Remove all containers and volumes
	docker compose down -v --remove-orphans
	docker system prune -f
