# StreamBox — Projet DevSecOps

Application de streaming type Netflix déployée en **infrastructure locale** (sans crédit cloud) avec une stack DevSecOps complète.

## Architecture

```
Internet
   │
   ▼
NGINX Ingress Controller (Kind - port 8080/8443)
   │
   ├── /api  ──► API (Node.js/Express) × 2-3 pods
   │                    │
   │               PostgreSQL (PVC local)
   │
   └── /     ──► Frontend (React/Nginx) × 2 pods

Monitoring Namespace:
  Prometheus + Grafana + Alertmanager + Loki + Promtail

CI/CD: GitHub Actions → ghcr.io → Kind (self-hosted runner)
IaC:   Terraform (provider Kind, Helm)
Conf:  Ansible
```

## Stack technique

| Couche | Technologie |
|---|---|
| Frontend | React 18 + Vite + React Router |
| API | Node.js 20 + Express + JWT + bcrypt |
| Base de données | PostgreSQL 16 |
| Conteneurs | Docker (multi-stage builds) |
| Orchestration | Kind (Kubernetes in Docker) |
| IaC | Terraform + provider `tehcyx/kind` |
| Configuration | Ansible |
| CI/CD | GitHub Actions + ghcr.io |
| Ingress | NGINX Ingress Controller |
| TLS | Cert-Manager (self-signed) |
| Monitoring | Prometheus + Grafana + Loki + Alertmanager |
| Sécurité | ESLint-security, npm audit, Trivy, tfsec, Gitleaks |
| SAST | SonarQube (via Docker local) |

## Prérequis

- **Docker Desktop** (avec WSL2 activé sur Windows)
- **Node.js 20+**
- **kubectl**
- **Kind** (`winget install Kubernetes.kind` sur Windows)
- **Helm** (`winget install Helm.Helm`)
- **Terraform** (`winget install Hashicorp.Terraform`)
- **Ansible** (WSL/Linux : `pip install ansible`)

## Démarrage rapide (Docker Compose — sans Kubernetes)

```bash
# Cloner le projet
git clone https://github.com/VOTRE_USER/streambox.git
cd streambox

# Copier la config
cp api/.env.example api/.env

# Lancer tous les services
docker compose up -d --build

# L'app est accessible sur :
# Frontend : http://localhost
# API :      http://localhost:3000
# Grafana :  http://localhost:3001 (admin/admin)
# Prometheus: http://localhost:9090
```

Comptes de démo :
- `demo@streambox.local` / `Demo1234!`
- `admin@streambox.local` / `Admin1234!`

## Déploiement Kubernetes (Kind)

### 1. Créer le cluster avec Terraform

```bash
cd terraform
terraform init
terraform apply -auto-approve

# Exporter le kubeconfig
export KUBECONFIG=$(terraform output -raw kubeconfig_path)
```

Terraform crée automatiquement :
- Cluster Kind (1 control-plane + 2 workers)
- Namespaces : `dev`, `prod`, `monitoring`
- NGINX Ingress Controller
- Cert-Manager (certificats self-signed)
- kube-prometheus-stack (Prometheus + Grafana + Alertmanager)
- Loki Stack

### 2. Déployer l'application

```bash
# Dev
make deploy-dev GITHUB_USER=votre_user

# Ajouter à /etc/hosts (ou C:\Windows\System32\drivers\etc\hosts)
echo "127.0.0.1 streambox.dev.local" >> /etc/hosts

# Accès : http://localhost:8080
# (NGINX Ingress écoute sur le port 8080 du host)
```

### 3. Accéder au monitoring

```bash
# Grafana
make monitoring-grafana
# → http://localhost:3001 (admin/admin)

# Prometheus
make monitoring-prometheus
# → http://localhost:9090
```

## CI/CD GitHub Actions

### Configuration

1. **Fork/push** le projet sur GitHub
2. Les images sont automatiquement publiées sur `ghcr.io` (GitHub Container Registry — **gratuit**)
3. Pour le CD (déploiement automatique), configurer un **self-hosted runner** sur votre machine :

```bash
# Dans GitHub : Settings → Actions → Runners → New self-hosted runner
# Suivre les instructions pour Linux/Windows
```

### Workflows

| Workflow | Déclencheur | Actions |
|---|---|---|
| `ci.yml` | Push/PR | ESLint, npm audit, tfsec, Gitleaks, Build images, Trivy |
| `cd-dev.yml` | CI succès sur `develop` | Deploy namespace `dev` |
| `cd-prod.yml` | Tag `v*.*.*` | Deploy namespace `prod` |

## Sécurité

### Pipeline de sécurité (DevSecOps)

```
Code Push
   │
   ├── ESLint + eslint-plugin-security  (SAST JS)
   ├── npm audit                         (SCA)
   ├── Gitleaks                          (Secret scanning)
   ├── tfsec                             (IaC scanning)
   │
   ▼ Build Docker image
   │
   ├── Trivy                             (Image scanning CVE)
   │
   ▼ Deploy
   │
   └── SonarQube (SAST complet — via `make sonar-scan`)
```

### Lancer toutes les scans localement

```bash
make scan-all
```

### SonarQube

```bash
# Démarrer SonarQube (Docker local)
make sonarqube-start

# Créer un token sur http://localhost:9000
# puis lancer l'analyse :
SONAR_TOKEN=xxx make sonar-scan
```

## Structure du projet

```
streambox/
├── .github/workflows/     # CI/CD GitHub Actions
├── frontend/              # React/Vite
│   ├── src/
│   │   ├── components/
│   │   ├── context/       # AuthContext (JWT)
│   │   ├── pages/         # Login, Catalog, MovieDetail
│   │   └── services/      # API client (axios)
│   ├── Dockerfile         # Multi-stage + nginx
│   └── nginx.conf
├── api/                   # Node.js/Express
│   ├── src/
│   │   ├── routes/        # auth, movies
│   │   ├── middleware/    # JWT auth
│   │   └── db/            # Pool PostgreSQL
│   └── Dockerfile         # Multi-stage, non-root user
├── db/
│   └── init.sql           # Schema + seed data (12 films)
├── k8s/
│   ├── namespaces.yaml
│   ├── dev/               # Deployments, Services, Ingress, Secrets
│   └── prod/              # StatefulSet PostgreSQL, HPA, TLS Ingress
├── terraform/             # Kind cluster + Helm releases
├── ansible/
│   ├── inventory/
│   └── playbooks/         # setup-tools, deploy-app, setup-sonarqube
├── monitoring/
│   ├── prometheus/        # prometheus.yml + alert.rules.yml
│   ├── grafana/           # Datasource provisioning
│   ├── loki/              # loki-config.yml
│   └── alertmanager/      # alertmanager.yml
├── security/
│   └── sonarqube/         # sonar-project.properties
├── docker-compose.yml     # Stack complète (dev local)
├── Makefile               # Toutes les commandes
└── README.md
```

## Commandes utiles

```bash
make help              # Liste toutes les commandes
make up                # Docker Compose (prod local)
make dev               # Docker Compose (hot-reload)
make cluster-up        # Créer cluster Kind + tout installer
make deploy-dev        # Déployer sur namespace dev
make monitoring-grafana # Port-forward Grafana
make scan-all          # Toutes les scans sécurité
make lint              # ESLint frontend + api
```

## Livraison GitHub

```bash
git init
git add .
git commit -m "feat: initial StreamBox DevSecOps project"
git remote add origin https://github.com/VOTRE_USER/streambox.git
git push -u origin main
```

> **Note** : Remplacer `GITHUB_USER` dans les manifests K8s par votre username GitHub avant de déployer.
