# StreamBox — Projet DevSecOps fil rouge

**Cours** : DevOps, Cloud & Infrastructure  
**Étudiant** : MENDY Hyppolite -- BEMBA Jovany 

**Dépôt** : https://github.com/Yazmhog27200/streambox  

---

## Sommaire

1. [Description du projet](#1-description-du-projet)
2. [Couverture des objectifs pédagogiques](#2-couverture-des-objectifs-pédagogiques)
3. [Architecture](#3-architecture)
4. [Stack technique](#4-stack-technique)
5. [Structure du dépôt](#5-structure-du-dépôt)
6. [Lancer le projet localement](#6-lancer-le-projet-localement)
7. [Déploiement Kubernetes (Kind)](#7-déploiement-kubernetes-kind)
8. [Pipeline CI/CD](#8-pipeline-cicd)
9. [Sécurité (DevSecOps)](#9-sécurité-devsecops)
10. [Monitoring & Observabilité](#10-monitoring--observabilité)
11. [Runbook](#11-runbook)
12. [Choix technique : sans crédit cloud](#12-choix-technique--sans-crédit-cloud)

---

## 1. Description du projet

StreamBox est une application web de streaming inspirée de Netflix, composée de :

- Un **frontend** React/Vite (catalogue de films, détail, login JWT)
- Une **API REST** Node.js/Express (authentification, films, notations)
- Une **base de données** PostgreSQL (utilisateurs, films, ratings)

L'ensemble est conteneurisé, orchestré par Kubernetes, provisionné par Terraform, configuré par Ansible, et déployé via une chaîne CI/CD GitHub Actions intégrant la sécurité à chaque étape.

---

## 2. Couverture des objectifs pédagogiques

| Objectif du cours | Implémentation dans ce projet |
|---|---|
| Infrastructure Cloud reproductible (Terraform) | `terraform/` — provider Kind, modules Helm pour Ingress/Cert-Manager/Prometheus/Loki |
| Automatisation Ansible + CI/CD | `ansible/playbooks/` (setup, deploy, SonarQube) + `.github/workflows/` (CI + CD dev/prod) |
| Conteneurisation Docker | Dockerfiles multi-stage non-root pour API et Frontend |
| Orchestration Kubernetes | Cluster Kind, namespaces dev/prod/monitoring, Deployments, StatefulSet, HPA, Ingress |
| Sécurité by design | ESLint-security (SAST), npm audit (SCA), Trivy (image), tfsec (IaC), Gitleaks (secrets) |
| Monitoring & Logging | Prometheus + Grafana + Alertmanager + Loki + Promtail via kube-prometheus-stack |
| Livrables qualité | Code, docs, schéma d'archi, Runbook (section 11), README complet |

---

## 3. Architecture

### Vue d'ensemble

```
┌─────────────────────────────────────────────────────────────┐
│                    Machine locale (Kind)                     │
│                                                             │
│  localhost:8080 / localhost:8443                            │
│       │                                                     │
│  ┌────▼──────────────────────────────────────────────────┐  │
│  │          NGINX Ingress Controller                      │  │
│  │   (remplace Azure Front Door / Application Gateway)   │  │
│  └──────────┬──────────────────────────┬─────────────────┘  │
│             │                          │                     │
│     /api/*  │                   /  *   │                     │
│             ▼                          ▼                     │
│  ┌─────────────────┐       ┌──────────────────┐             │
│  │  API (×2 pods)  │       │ Frontend (×2 pods│             │
│  │  Node.js/Express│       │  React + Nginx)  │             │
│  │  namespace: dev │       │  namespace: dev  │             │
│  └────────┬────────┘       └──────────────────┘             │
│           │                                                  │
│  ┌────────▼────────┐                                        │
│  │   PostgreSQL    │   ← PVC (stockage local, simule Azure  │
│  │  (Deployment    │        Storage / CSI)                  │
│  │   dev / SS prod)│                                        │
│  └─────────────────┘                                        │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐   │
│  │              Namespace: monitoring                    │   │
│  │  Prometheus ── Grafana   Alertmanager   Loki+Promtail│   │
│  └──────────────────────────────────────────────────────┘   │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐   │
│  │   Cert-Manager (TLS self-signed — simule Let's       │   │
│  │   Encrypt / Azure Key Vault pour les certificats)    │   │
│  └──────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘

CI/CD :  GitHub Actions ──► ghcr.io ──► Kind (self-hosted runner)
IaC :    Terraform (local backend, provider tehcyx/kind)
Config : Ansible (localhost / VMs distantes)
```

### Namespaces Kubernetes

| Namespace | Contenu |
|---|---|
| `dev` | frontend, api (×2 replicas), postgres, Ingress |
| `prod` | frontend (×2), api (×3 + HPA), postgres StatefulSet, TLS Ingress |
| `monitoring` | kube-prometheus-stack, Loki, Alertmanager |
| `ingress-nginx` | NGINX Ingress Controller |
| `cert-manager` | Cert-Manager + ClusterIssuer self-signed |

---

## 4. Stack technique

| Composant | Technologie | Fichiers clés |
|---|---|---|
| Frontend | React 18 + Vite + React Router | `frontend/src/` |
| API | Node.js 20 + Express + JWT + bcrypt | `api/src/` |
| Base de données | PostgreSQL 16 | `db/init.sql` |
| Conteneurs | Docker (multi-stage, user non-root) | `*/Dockerfile` |
| Dev local | Docker Compose | `docker-compose.yml` |
| Orchestration | Kubernetes via Kind (local) | `k8s/` |
| IaC | Terraform + provider Kind + Helm | `terraform/` |
| Configuration | Ansible | `ansible/` |
| CI/CD | GitHub Actions + ghcr.io | `.github/workflows/` |
| Ingress | NGINX Ingress Controller | `k8s/dev/ingress.yaml` |
| TLS | Cert-Manager (self-signed) | `k8s/cert-manager/` |
| Monitoring | Prometheus + Grafana + Alertmanager | `monitoring/` |
| Logs | Loki + Promtail | `monitoring/loki/` |
| SAST | ESLint-security + SonarQube | `security/sonarqube/` |
| SCA | npm audit | CI workflow |
| Image scan | Trivy | CI workflow |
| IaC scan | tfsec | CI workflow |
| Secret scan | Gitleaks | CI workflow |

---

## 5. Structure du dépôt

```
streambox/
├── .github/
│   └── workflows/
│       ├── ci.yml          # Lint · SAST · SCA · Trivy · tfsec · Gitleaks · Build · Push
│       ├── cd-dev.yml      # Déploiement automatique → namespace dev
│       └── cd-prod.yml     # Déploiement sur tag vX.X.X → namespace prod
│
├── frontend/               # React/Vite
│   ├── src/
│   │   ├── context/        # AuthContext (gestion JWT)
│   │   ├── pages/          # Login · Catalogue · Détail film
│   │   ├── components/     # Navbar · MovieCard
│   │   └── services/       # Client axios + intercepteurs JWT
│   ├── Dockerfile          # Multi-stage : node build → nginx runner
│   └── nginx.conf          # Proxy /api + sécurité headers + gzip
│
├── api/                    # Node.js/Express
│   ├── src/
│   │   ├── routes/         # auth.js · movies.js (pagination + cache)
│   │   ├── middleware/      # auth.js (validation JWT)
│   │   └── db/             # Pool PostgreSQL
│   └── Dockerfile          # Multi-stage, utilisateur non-root
│
├── db/
│   └── init.sql            # Schema complet + seed (12 films + 2 users)
│
├── k8s/
│   ├── namespaces.yaml
│   ├── cert-manager/       # ClusterIssuer self-signed
│   ├── dev/                # ConfigMap · Secret · Postgres · API · Frontend · Ingress
│   ├── prod/               # StatefulSet · HPA · Ingress TLS
│   └── monitoring/         # Ingress Grafana/Prometheus
│
├── terraform/
│   ├── providers.tf        # Kind + Kubernetes + Helm providers, backend local
│   ├── main.tf             # Cluster Kind + Namespaces + Nginx + Cert-Manager + Prometheus + Loki
│   ├── variables.tf
│   └── outputs.tf
│
├── ansible/
│   ├── ansible.cfg
│   ├── inventory/hosts.yml
│   └── playbooks/
│       ├── setup-tools.yml       # Install Docker · Kind · kubectl · Helm · Trivy
│       ├── deploy-app.yml        # Déploiement sur namespace dev ou prod
│       └── setup-sonarqube.yml   # SonarQube via Docker (simule VM tierce)
│
├── monitoring/
│   ├── prometheus/
│   │   ├── prometheus.yml        # Scrape configs (API + K8s pods)
│   │   └── alert.rules.yml       # Règles : APIDown · HighErrorRate · PodCrashLoop · HighMemory
│   ├── grafana/provisioning/     # Datasources auto (Prometheus + Loki)
│   ├── loki/loki-config.yml
│   └── alertmanager/alertmanager.yml
│
├── security/
│   └── sonarqube/sonar-project.properties
│
├── docker-compose.yml      # Stack complète dev local (DB + API + Frontend + Monitoring)
├── docker-compose.dev.yml  # Override hot-reload
├── Makefile                # Toutes les commandes (make help)
└── README.md
```

---

## 6. Lancer le projet localement

### Prérequis

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (avec WSL2 sur Windows)
- Node.js 20+ (optionnel, pour dev sans Docker)

### Démarrage en 3 commandes

```bash
git clone https://github.com/Yazmhog27200/streambox.git
cd streambox
cp api/.env.example api/.env
docker compose up -d --build
```

| Service | URL | Identifiants |
|---|---|---|
| Application | http://localhost | `demo@streambox.local` / `Demo1234!` |
| API | http://localhost:3000/health | — |
| Grafana | http://localhost:3001 | `admin` / `admin` |
| Prometheus | http://localhost:9090 | — |
| Alertmanager | http://localhost:9093 | — |

### Arrêt

```bash
docker compose down          # arrêter
docker compose down -v       # arrêter + supprimer les volumes
```

---

## 7. Déploiement Kubernetes (Kind)

### Prérequis supplémentaires

```bash
# Windows (winget)
winget install Kubernetes.kind
winget install kubernetes.kubectl
winget install Helm.Helm
winget install Hashicorp.Terraform
```

### Étape 1 — Créer le cluster avec Terraform

```bash
cd terraform
terraform init
terraform apply -auto-approve
```

Terraform provisionne automatiquement :
- Cluster Kind (1 control-plane exposé sur ports 8080/8443 + 2 workers)
- Namespaces `dev`, `prod`, `monitoring`
- NGINX Ingress Controller (via Helm)
- Cert-Manager + ClusterIssuer self-signed (via Helm)
- kube-prometheus-stack : Prometheus + Grafana + Alertmanager (via Helm)
- Loki Stack : Loki + Promtail (via Helm)

```bash
# Vérifier le cluster
kubectl get nodes
kubectl get pods -A
```

### Étape 2 — Déployer l'application

```bash
# Déployer sur le namespace dev
make deploy-dev

# Ajouter à C:\Windows\System32\drivers\etc\hosts :
# 127.0.0.1  streambox.dev.local
```

L'application est disponible sur **http://localhost:8080**

### Étape 3 — Accéder au monitoring

```bash
# Grafana (port-forward)
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3001:80
# → http://localhost:3001  (admin/admin)

# Prometheus
kubectl port-forward -n monitoring svc/kube-prometheus-stack-prometheus 9090:9090
# → http://localhost:9090
```

### Déploiement prod (sur tag git)

```bash
git tag v1.0.0
git push origin v1.0.0
# → déclenche cd-prod.yml : deploy namespace prod avec StatefulSet + HPA + TLS
```

---

## 8. Pipeline CI/CD

```
Push / PR
    │
    ├─ api-lint-test ──── ESLint (SAST) + npm audit (SCA) + Jest
    ├─ frontend-lint ──── ESLint + npm audit + vite build
    ├─ iac-scan ──────── tfsec + tflint (Terraform)
    └─ secret-scan ───── Gitleaks (tout l'historique git)
                │
                ▼ (si push sur main/develop)
         build-push
                │
                ├── Build image API   → ghcr.io/Yazmhog27200/streambox-api
                └── Build image Front → ghcr.io/Yazmhog27200/streambox-frontend
                │
                ▼
         image-scan
                ├── Trivy API image   (CRITICAL + HIGH CVE)
                └── Trivy Front image → SARIF uploadé dans GitHub Security tab
                │
                ▼
    cd-dev.yml (branche develop, self-hosted runner)
         └── kubectl apply → namespace dev → smoke test

    cd-prod.yml (tag v*.*.*)
         └── kubectl apply → namespace prod → StatefulSet + HPA + TLS
```

**Fichiers :** [.github/workflows/ci.yml](.github/workflows/ci.yml) · [cd-dev.yml](.github/workflows/cd-dev.yml) · [cd-prod.yml](.github/workflows/cd-prod.yml)

> Le CD nécessite un **self-hosted runner** configuré sur la machine locale (GitHub → Settings → Actions → Runners).

---

## 9. Sécurité (DevSecOps)

### Intégration dans le cycle de vie

| Phase | Outil | Type | Fichier |
|---|---|---|---|
| Développement | ESLint + `eslint-plugin-security` | SAST | `api/.eslintrc.json` |
| Développement | npm audit | SCA (dépendances) | CI workflow |
| Commit | Gitleaks | Secret scanning | CI workflow |
| IaC | tfsec | IaC scanning | CI workflow |
| Build | Trivy | Image scanning (CVE) | CI workflow |
| Post-build | SonarQube | SAST complet | `security/sonarqube/` |
| Runtime | NGINX Ingress rate-limit | WAF basique | `k8s/dev/ingress.yaml` |
| Runtime | Helmet.js (API) | Headers sécurité | `api/src/app.js` |
| Runtime | express-rate-limit | Anti-bruteforce | `api/src/app.js` |

### Pratiques appliquées dans le code

- **Dockerfiles non-root** : utilisateur dédié `nodeuser` (API) et `nginxuser` (Frontend)
- **Secrets en K8s Secrets** (pas dans les ConfigMaps ni le code)
- **JWT avec expiration 24h**, validation stricte côté middleware
- **Passwords hashés** avec bcrypt (cost factor 12)
- **SQL paramétré** (pas de concaténation, protection injection SQL)
- **Limite de taille des requêtes** : `10kb` max sur l'API

### Lancer toutes les scans localement

```bash
make scan-all        # lint + npm audit + trivy + tfsec + gitleaks

# SonarQube (SAST complet)
make sonarqube-start                    # démarre SonarQube sur http://localhost:9000
SONAR_TOKEN=xxx make sonar-scan         # analyse le projet
```

---

## 10. Monitoring & Observabilité

### Composants déployés

| Outil | Rôle | Accès |
|---|---|---|
| **Prometheus** | Collecte métriques (API, pods K8s, node) | `port-forward 9090` |
| **Grafana** | Dashboards (métriques + logs) | `port-forward 3001` |
| **Alertmanager** | Gestion et routage des alertes | `port-forward 9093` |
| **Loki** | Agrégation des logs des pods | Via Grafana |
| **Promtail** | Agent de collecte des logs K8s | DaemonSet |

### Règles d'alerte configurées

| Alerte | Condition | Sévérité |
|---|---|---|
| `APIDown` | API injoignable > 1 min | critical |
| `HighErrorRate` | > 5% de réponses 5xx sur 5 min | warning |
| `PostgreSQLDown` | PostgreSQL injoignable > 1 min | critical |
| `HighMemoryUsage` | > 85% de la limite mémoire | warning |
| `PodCrashLooping` | Restarts détectés sur 15 min | warning |

**Fichiers :** [monitoring/prometheus/alert.rules.yml](monitoring/prometheus/alert.rules.yml) · [monitoring/alertmanager/alertmanager.yml](monitoring/alertmanager/alertmanager.yml)

---

## 11. Runbook

### RB-01 — Démarrer l'environnement local (Docker Compose)

```bash
cd streambox
docker compose up -d --build     # démarrer
docker compose ps                # vérifier l'état
docker compose logs -f api       # suivre les logs de l'API
docker compose down              # arrêter
```

### RB-02 — Créer / détruire le cluster Kind

```bash
cd terraform
terraform apply -auto-approve    # créer
terraform destroy -auto-approve  # détruire

kind get clusters                # lister les clusters
kubectl config current-context   # vérifier le contexte actif
```

### RB-03 — Déployer l'application sur Kind

```bash
# Dev
make deploy-dev

# Prod (après build CI)
make deploy-prod

# Vérifier les pods
kubectl get pods -n dev
kubectl get pods -n prod
kubectl get ingress -n dev
```

### RB-04 — Accéder au monitoring (port-forward)

```bash
kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3001:80 &
kubectl port-forward -n monitoring svc/kube-prometheus-stack-prometheus 9090:9090 &
kubectl port-forward -n monitoring svc/streambox-alertmanager 9093:9093 &
```

### RB-05 — Déboguer un pod en erreur

```bash
kubectl get pods -n dev                          # identifier le pod
kubectl describe pod <pod-name> -n dev           # voir les events
kubectl logs <pod-name> -n dev                   # lire les logs
kubectl logs <pod-name> -n dev --previous        # logs avant crash
kubectl exec -it <pod-name> -n dev -- sh         # entrer dans le pod
```

### RB-06 — Rollback d'un déploiement

```bash
kubectl rollout history deployment/api -n dev           # voir l'historique
kubectl rollout undo deployment/api -n dev              # rollback
kubectl rollout undo deployment/api -n dev --to-revision=2  # version précise
kubectl rollout status deployment/api -n dev            # vérifier
```

### RB-07 — Mise à jour d'un secret

```bash
# Modifier le fichier
vim k8s/dev/secrets.yaml

# Appliquer
kubectl apply -f k8s/dev/secrets.yaml

# Redémarrer les pods pour prendre en compte
kubectl rollout restart deployment/api -n dev
```

### RB-08 — Lancer SonarQube

```bash
make sonarqube-start
# Attendre ~2 min puis ouvrir http://localhost:9000
# Login : admin / admin → changer le mot de passe
# Créer un projet "streambox" → générer un token
SONAR_TOKEN=<token> make sonar-scan
```

### RB-09 — Scaler manuellement l'API

```bash
# Manuellement
kubectl scale deployment/api --replicas=5 -n prod

# Vérifier le HPA (autoscaling automatique)
kubectl get hpa -n prod
kubectl describe hpa api-hpa -n prod
```

### RB-10 — Vérifier les scans de sécurité

```bash
make lint            # ESLint frontend + api
make sca             # npm audit
make scan-images     # Trivy (nécessite build local préalable)
make scan-iac        # tfsec
make scan-secrets    # Gitleaks
```

---

## 12. Choix technique : sans crédit cloud

Le projet a été conçu pour être **100% fonctionnel sans crédit cloud**, en remplaçant chaque service Azure par un équivalent local :

| Service Azure (cours) | Équivalent local utilisé | Justification |
|---|---|---|
| AKS | **Kind** (Kubernetes in Docker) | Kubernetes complet, même API |
| Azure Database for PostgreSQL | **PostgreSQL dans K8s** (StatefulSet + PVC) | Comportement identique |
| Azure Key Vault | **Kubernetes Secrets** | Même principe d'injection |
| Azure Storage (CSI) | **PersistentVolume local** | Même API K8s |
| Azure Front Door / App Gateway (WAF) | **NGINX Ingress** + rate-limit | Même fonction de proxy/WAF |
| Let's Encrypt / Azure certs | **Cert-Manager** self-signed | Même workflow, certificat local |
| Azure Container Registry | **ghcr.io** (GitHub, gratuit) | Registry Docker standard |
| Azure Monitor | **Prometheus + Grafana + Loki** | Stack open-source équivalente |

> Cette approche permet de valider **toutes les compétences DevSecOps** du projet sans contrainte budgétaire. La migration vers Azure serait essentiellement un changement de providers Terraform (`azurerm` au lieu de `kind`) et de quelques valeurs de configuration.
