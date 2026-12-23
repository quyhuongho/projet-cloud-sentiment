# API d'analyse de sentiment

> Mini-projet **« Mettre en production une API de machine learning »**
> Module *Big data et architecture d'externalisation*, Master IA & Data Computing, INSA Hauts-de-France / UPHF.

L'application analyse des avis de films en français et détermine si chaque avis est positif ou négatif, avec un score de confiance.

L'objectif du projet est de mettre cette application en production en utilisant Docker, GitHub Actions, Kubernetes et Grafana Cloud.

---

## Sommaire

1. [Les 5 étapes du projet](#1-les-5-étapes-du-projet)
2. [Récupérer le dépôt](#2-récupérer-le-dépôt)
3. [Comprendre l'application](#3-comprendre-lapplication)
4. [Lancer l'application sur votre PC](#4-lancer-lapplication-sur-votre-pc)
5. [Tester l'application](#5-tester-lapplication)
6. [Configurer l'application](#6-configurer-lapplication)
7. [Référence : routes et métriques](#7-référence--routes-et-métriques)
8. [Problèmes fréquents](#8-problèmes-fréquents)
9. [Exécution avec Docker Compose](#9-exécution-avec-docker-compose)
10. [Déploiement sur Kubernetes](#10-déploiement-sur-kubernetes)
11. [Observabilité et supervision avec Grafana Cloud](#11-observabilité-et-supervision-avec-grafana-cloud)
12. [Déploiement Canary et rollback (bonus)](#12-déploiement-canary-et-rollback-bonus)
13. [Scan de sécurité avec Trivy](#13-scan-de-sécurité-avec-trivy)
14. [Définition et suivi d'un SLO](#14-définition-et-suivi-dun-slo)
15. [Autoscaling avec HPA](#15-autoscaling-avec-hpa)
16. [Déploiement avec Helm](#16-déploiement-avec-helm)
17. [Petit glossaire](#17-petit-glossaire)
---

## 1. Les 5 étapes du projet

| Étape | Objectif | Outil principal |
|---|---|---|
| 1. Conteneurisation | Conteneuriser l'application et sa base de données | Docker |
| 2. CI/CD | Automatiser les tests, le build et la publication de l'image | GitHub Actions |
| 3. Déploiement | Déployer l'application sur un cluster | Kubernetes |
| 4. Supervision | Suivre les métriques et configurer des alertes | Grafana Cloud |
| 5. Architecture Cloud | Proposer une architecture cloud et estimer son coût | Note d'architecture |

## 2. Récupérer le dépôt

```bash
git clone https://github.com/quyhuongho/projet-cloud-sentiment.git
cd projet-cloud-sentiment
```

Le dépôt est public. Aucun mot de passe ni jeton d'accès ne doit être enregistré dans Git.

## 3. Comprendre l'application

```mermaid
flowchart LR
    U["Navigateur ou curl"] -->|"POST /predict"| A["API FastAPI"]
    A -->|"charge au démarrage"| M[("Modèle v1 ou v2")]
    A -->|"enregistre chaque prédiction"| D[("Base de données")]
    S["Outil de supervision"] -->|"GET /metrics"| A
```

| Dossier ou fichier | Contenu |
|---|---|
| `app/main.py` | Les routes de l'API |
| `app/model.py` | Le chargement du modèle et la prédiction |
| `app/db.py` | L'historique des prédictions en base de données |
| `app/metrics.py` | Les métriques exposées pour la supervision |
| `app/config.py` | La configuration de l'application |
| `app/static/` | La page web de test |
| `models/` | Les modèles v1 (89,5 %) et v2 (94,3 %) |
| `tests/` | Les tests automatisés |
| `training/` | Le script d'entraînement des modèles |
| `requirements.txt` | Les bibliothèques Python nécessaires |
| `requirements-dev.txt` | Les dépendances de développement et de test |
| `Dockerfile` | La construction de l'image Docker |
| `.dockerignore` | Les fichiers exclus du contexte de build |
| `compose.yaml` | La configuration des services Docker Compose |
| `.github/workflows/ci.yml` | Le pipeline CI/CD |
| `k8s/` | Les manifests Kubernetes |
| `k8s/canary/` | Les manifests du déploiement Canary |
| `monitoring/` | La configuration de Grafana Alloy, du dashboard et des alertes |
## 4. Lancer l'application sur votre PC

### Prérequis

- Python 3.12
- Git

Toutes les commandes sont exécutées depuis la racine du projet.

### 1. Création de l'environnement virtuel

```bash
python -m venv .venv
```

### 2. Activation de l'environnement virtuel

| Système | Commande |
|---|---|
| Linux, macOS | `source .venv/bin/activate` |
| Windows, PowerShell | `.venv\Scripts\Activate.ps1` |
| Windows, CMD | `.venv\Scripts\activate.bat` |

### 3. Installation des dépendances

```bash
pip install -r requirements-dev.txt
```

### 4. Démarrage de l'API

```bash
uvicorn app.main:app --reload
```

L'application est accessible sur http://localhost:8000.

Pour arrêter l'application, utiliser `Ctrl+C`.

## 5. Tester l'application

### Interface web

Ouvrir http://localhost:8000 et saisir un avis de film.

La documentation interactive de l'API est disponible sur http://localhost:8000/docs.

### Test sous Linux ou macOS

```bash
curl -X POST http://localhost:8000/predict \
  -H "Content-Type: application/json" \
  -d '{"text": "Un film magnifique, je le recommande !"}'
```

### Test sous Windows PowerShell

```powershell
Invoke-RestMethod -Method Post -Uri http://localhost:8000/predict -ContentType "application/json" -Body '{"text": "Un film magnifique, je le recommande !"}'
```

Exemple de réponse :

```json
{
  "label": "positif",
  "confidence": 0.97,
  "model_version": "v1"
}
```

### Tests automatisés

```bash
pytest
ruff check .
ruff format --check .
```

### Pipeline CI/CD

Le pipeline GitHub Actions est défini dans `.github/workflows/ci.yml`.

Il est déclenché à chaque push et pull request.

- Vérification du code avec Ruff.
- Exécution des tests avec Pytest.
- Construction de l'image Docker.
- Publication de l'image sur GHCR lors d'un push.

Les images publiées disposent d'un tag SHA. Le tag de version `1.0.0` est également publié sur la branche principale.

La branche `main` est protégée. La fusion d'une pull request nécessite la réussite des vérifications du pipeline.

Les images sont disponibles sur :

https://github.com/quyhuongho/projet-cloud-sentiment/pkgs/container/projet-cloud-sentiment

## 6. Configurer l'application

La configuration de l'application est définie par des variables d'environnement.

| Variable | Valeur par défaut | Rôle |
|---|---|---|
| `MODEL_VERSION` | `v1` | Version du modèle utilisé |
| `MODELS_DIR` | `models` | Dossier contenant les modèles |
| `DATABASE_URL` | `sqlite:///./predictions.db` | Adresse de la base de données |
| `FAULT_ERROR_RATE` | `0` | Taux d'erreurs simulées |
| `FAULT_LATENCY_MS` | `0` | Latence simulée en millisecondes |

### Base de données

SQLite est utilisé par défaut pour les tests locaux.

Docker Compose et Kubernetes utilisent PostgreSQL.

Exemple d'adresse de connexion :

```text
postgresql+psycopg://utilisateur:motdepasse@serveur:5432/sentiment
```

La table des prédictions est créée automatiquement au démarrage de l'application.

### Simulation de pannes

Les variables `FAULT_ERROR_RATE` et `FAULT_LATENCY_MS` permettent de simuler des erreurs et des ralentissements pour tester la supervision.

## 7. Référence : routes et métriques

### Routes de l'API

| Route | Fonction |
|---|---|
| `POST /predict` | Analyse un avis de film |
| `GET /history?limit=10` | Affiche les dernières prédictions |
| `GET /health` | Vérifie l'API et la base de données |
| `GET /health/live` | Vérifie uniquement l'API |
| `GET /metrics` | Expose les métriques au format Prometheus |
| `GET /` | Affiche l'interface web |

### Métriques

| Métrique | Type | Description |
|---|---|---|
| `http_requests_total` | Compteur | Nombre de requêtes par route et code de réponse |
| `http_request_duration_seconds` | Histogramme | Temps de réponse par route |
| `predictions_total` | Compteur | Nombre de prédictions par modèle et résultat |
| `prediction_confidence` | Histogramme | Confiance des prédictions par modèle |
| `model_info` | Jauge | Modèle chargé et précision |

## 8. Problèmes fréquents

### Python n'est pas reconnu

Vérifier la version installée :

```bash
python --version
```

### PowerShell refuse d'activer l'environnement virtuel

Utiliser l'invite de commandes Windows (CMD) :

```cmd
.venv\Scripts\activate.bat
```

### ModuleNotFoundError

Vérifier que le terminal se trouve à la racine du projet et que les dépendances sont installées.

### Le port 8000 est déjà utilisé

Arrêter l'application ou les services qui utilisent ce port avant de démarrer un autre environnement.

### L'API répond 503 sur /health

Vérifier que PostgreSQL fonctionne et que la variable `DATABASE_URL` est correctement configurée.

### Un pod Kubernetes ne démarre pas

```powershell
kubectl get pods -n sentiment
kubectl describe pod NOM_DU_POD -n sentiment
kubectl logs NOM_DU_POD -n sentiment
kubectl get events -n sentiment --sort-by=.lastTimestamp
```

## 9. Exécution avec Docker Compose

### Prérequis

- Docker Desktop
- Docker Compose

### 1. Configuration de l'environnement

Créer le fichier `.env` à partir du fichier `.env.example` :

```powershell
Copy-Item .env.example .env
```

Définir le mot de passe PostgreSQL dans le fichier `.env`.

Utiliser un mot de passe composé de lettres et de chiffres pour éviter les problèmes liés à l'adresse de connexion PostgreSQL.

Le fichier `.env` ne doit pas être publié sur GitHub.

### 2. Construction et démarrage des services

```bash
docker compose up -d --build
```

### 3. Vérification de l'état des services

```bash
docker compose ps
```

Le service API doit être démarré et PostgreSQL doit être à l'état `healthy`.

### 4. Accès à l'application

- Interface web : http://localhost:8000
- Documentation API : http://localhost:8000/docs
- État de santé : http://localhost:8000/health

### 5. Mesure des ressources

```bash
docker stats
```

Cette commande permet de mesurer la consommation de CPU et de mémoire des conteneurs au repos et en charge.

### 6. Arrêt des services

```bash
docker compose down
```

Les données PostgreSQL sont conservées dans le volume persistant `postgres-data`.

Attention : la commande `docker compose down -v` supprime également le volume et les données associées.

## 10. Déploiement sur Kubernetes

### Prérequis

- Docker Desktop avec Kubernetes activé
- kubectl
- Git

Les commandes suivantes sont exécutées depuis la racine du projet avec PowerShell.

### Architecture du déploiement

```mermaid
flowchart TD
    U["Utilisateur - localhost:8000"] --> S["Service API - LoadBalancer"]
    S --> A1["Pod API 1"]
    S --> A2["Pod API 2"]
    A1 --> DB["Service PostgreSQL - ClusterIP"]
    A2 --> DB
    DB --> P["Pod PostgreSQL"]
    P --> V["PVC - 1 Gi"]
    C["ConfigMap"] -.-> A1
    C -.-> A2
    SE["Secret"] -.-> A1
    SE -.-> A2
    SE -.-> P
```

### 1. Vérification du cluster

```powershell
kubectl config use-context docker-desktop
kubectl get nodes
```

Le nœud doit être à l'état `Ready`.

Si Docker Compose est encore en cours d'exécution, arrêter les services pour libérer le port 8000.

```powershell
docker compose down
```

### 2. Création du namespace

```powershell
kubectl apply -f k8s/00-namespace.yaml
```

### 3. Création du Secret PostgreSQL

Si le fichier `.env` n'existe pas, le créer à partir du fichier `.env.example` :

```powershell
Copy-Item .env.example .env
```

Définir un mot de passe PostgreSQL composé de lettres et de chiffres dans le fichier `.env`.

Récupérer le mot de passe :

```powershell
$password = (Get-Content .env | Where-Object { $_ -match '^POSTGRES_PASSWORD=' }) -replace '^POSTGRES_PASSWORD=', ''
```

Vérifier que le mot de passe n'est pas vide sans afficher sa valeur :

```powershell
$password.Length
```

Si la longueur est supérieure à 0, créer le Secret :

```powershell
kubectl create secret generic postgres-secret -n sentiment `
  --from-literal="POSTGRES_USER=sentiment" `
  --from-literal="POSTGRES_PASSWORD=$password" `
  --from-literal="POSTGRES_DB=sentiment" `
  --from-literal="DATABASE_URL=postgresql+psycopg://sentiment:${password}@postgres:5432/sentiment"
```

Vérifier la création du Secret :

```powershell
kubectl describe secret postgres-secret -n sentiment
```

Le Secret doit contenir quatre clés et le mot de passe ne doit pas être vide.

Supprimer la variable temporaire :

```powershell
Remove-Variable password
```

Le fichier `.env` et les identifiants PostgreSQL ne doivent pas être enregistrés dans Git.

### 4. Déploiement de PostgreSQL

```powershell
kubectl apply -f k8s/10-postgres-pvc.yaml
kubectl apply -f k8s/20-postgres-deployment.yaml
kubectl apply -f k8s/21-postgres-service.yaml

kubectl rollout status deployment/postgres -n sentiment
```

PostgreSQL utilise l'image `postgres:16-alpine`, un replica et un PVC de 1 Gi.

Le Service PostgreSQL est de type `ClusterIP`.

### 5. Déploiement de l'API

```powershell
kubectl apply -f k8s/30-api-configmap.yaml
kubectl apply -f k8s/40-api-deployment.yaml
kubectl apply -f k8s/41-api-service.yaml

kubectl rollout status deployment/api -n sentiment
```

L'API utilise l'image publiée sur GHCR :

```text
ghcr.io/quyhuongho/projet-cloud-sentiment:sha-6ebcd39
```

Deux replicas sont déployés et accessibles via un Service de type `LoadBalancer`.

### 6. Vérification du déploiement

```powershell
kubectl get deployments,pods,services,pvc,configmaps,secrets -n sentiment
```

Résultats attendus :

- Deux pods API à l'état `1/1 Running`.
- Un pod PostgreSQL à l'état `1/1 Running`.
- Un PVC à l'état `Bound`.
- Un Service API de type `LoadBalancer`.
- Un Service PostgreSQL de type `ClusterIP`.

### 7. Vérification des ressources

```powershell
kubectl describe node docker-desktop
```

Les requests et limits sont configurées pour chaque conteneur.

| Conteneur | Ressource | Requests | Limits |
|---|---|---:|---:|
| API | CPU | 100m | 500m |
| API | Mémoire | 128Mi | 256Mi |
| PostgreSQL | CPU | 100m | 500m |
| PostgreSQL | Mémoire | 64Mi | 128Mi |

### 8. Accès à l'application

- Interface web : http://localhost:8000
- Documentation API : http://localhost:8000/docs
- Readiness : http://localhost:8000/health
- Liveness : http://localhost:8000/health/live

Effectuer une prédiction depuis l'interface web et vérifier son enregistrement dans l'historique.

### 9. Vérification des probes

La readiness probe utilise `/health` pour vérifier l'API et PostgreSQL.

La liveness probe utilise `/health/live` pour vérifier uniquement l'API.

Pour simuler une panne de PostgreSQL :

```powershell
kubectl scale deployment postgres --replicas=0 -n sentiment
kubectl get pods -n sentiment
```

Attendre que les deux pods API passent à l'état `0/1` sans redémarrage.

Relancer PostgreSQL :

```powershell
kubectl scale deployment postgres --replicas=1 -n sentiment
kubectl rollout status deployment/postgres -n sentiment
kubectl get pods -n sentiment
```

Les pods API doivent retrouver automatiquement l'état `1/1` après le rétablissement de PostgreSQL.

### 10. Vérification de la continuité de service

Dans un premier terminal, créer un pod de test :

```powershell
kubectl run essai --rm -it --restart=Never --image=curlimages/curl -n sentiment -- sh
```

Dans le shell du pod, lancer la boucle suivante :

```bash
while true; do
  date +%H:%M:%S
  curl --max-time 2 -sS -o /dev/null -w "%{http_code}\n" http://api:8000/health
  sleep 0.5
done
```

Dans un deuxième terminal, afficher les pods :

```powershell
kubectl get pods -n sentiment
```

Supprimer un des deux pods API en utilisant son nom réel :

```powershell
kubectl delete pod NOM_DU_POD_API -n sentiment
kubectl get pods -n sentiment -w
```

Kubernetes doit créer automatiquement un nouveau pod API.

Vérifier que les requêtes continuent à recevoir des réponses HTTP 200 pendant le remplacement du pod.

Pour terminer le test, arrêter la boucle avec `Ctrl+C`, puis saisir `exit` dans le premier terminal. Arrêter également la surveillance des pods avec `Ctrl+C` dans le deuxième terminal.

### 11. Suppression du déploiement

```powershell
kubectl delete namespace sentiment
```

Attention : cette commande supprime toutes les ressources du namespace, y compris le Secret, le PVC et les données PostgreSQL.

Pour recréer le déploiement, suivre les étapes précédentes à partir de la création du namespace.


## 11. Observabilité et supervision avec Grafana Cloud

### Prérequis

- Application déployée sur Kubernetes (voir section 10)
- Helm
- Compte Grafana Cloud avec une instance dans une région européenne

Les commandes suivantes sont exécutées depuis la racine du projet avec PowerShell.

### Architecture de la supervision

```mermaid
flowchart LR
    A["Pods API - /metrics"] --> G["Grafana Alloy"]
    K["Kubelet - cAdvisor"] --> G
    G -->|"Remote Write - HTTPS"| P["Grafana Cloud - Prometheus"]
    P --> D["Dashboard"]
    P --> R["Règle d'alerte"]
    R --> E["Notification par e-mail"]
```

Grafana Alloy collecte les métriques toutes les 15 secondes et les transmet à Grafana Cloud. Aucun serveur Prometheus ou Grafana supplémentaire n'est installé sur le cluster local.

### 1. Configuration de Grafana Cloud

Créer un compte sur https://grafana.com et sélectionner une région européenne.

Utiliser l'offre gratuite de Grafana Cloud.

Depuis le portail Grafana Cloud, accéder aux informations de l'instance Prometheus et récupérer :

- L'URL Remote Write.
- L'identifiant de l'instance Prometheus (Username / Instance ID).
- Un Access Token disposant de la permission `metrics:write`.

Ne jamais enregistrer le token dans Git.

### 2. Création du namespace et du Secret

```powershell
kubectl create namespace monitoring
```

Saisir les informations de connexion à Grafana Cloud :

```powershell
$url = Read-Host "Prometheus Remote Write URL"
$user = Read-Host "Prometheus Instance ID"
$secureToken = Read-Host "Grafana Access Token" -AsSecureString
$token = [System.Net.NetworkCredential]::new("", $secureToken).Password
```

Créer le Secret Kubernetes :

```powershell
kubectl create secret generic grafana-cloud -n monitoring `
  --from-literal="url=$url" `
  --from-literal="user=$user" `
  --from-literal="token=$token"
```

Vérifier la création du Secret sans afficher les valeurs :

```powershell
kubectl describe secret grafana-cloud -n monitoring
```

Le Secret doit contenir trois clés : `url`, `user` et `token`.

Supprimer les variables temporaires :

```powershell
Remove-Variable token, secureToken
```

### 3. Installation de Grafana Alloy

Vérifier que Helm est installé :

```powershell
helm version
```

Ajouter le dépôt Helm de Grafana :

```powershell
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update
```

Installer Alloy :

```powershell
helm install alloy grafana/alloy -n monitoring -f monitoring/alloy-values.yaml
```

Vérifier le déploiement :

```powershell
kubectl get pods -n monitoring
kubectl rollout status deployment/alloy -n monitoring
```

Alloy est déployé avec un seul replica afin d'éviter la collecte multiple des mêmes métriques.

Le fichier `monitoring/alloy-values.yaml` définit :

- La découverte automatique des pods API.
- La collecte des métriques exposées sur `/metrics`.
- La collecte des métriques CPU et mémoire via cAdvisor.
- Les permissions RBAC nécessaires.
- L'envoi des métriques vers Grafana Cloud.
- La récupération des identifiants depuis le Secret Kubernetes.

### 4. Vérification de la collecte des métriques

Dans Grafana Cloud, ouvrir Explore et sélectionner la source de données Prometheus.

Exécuter la requête suivante :

```promql
up{job="sentiment-api"}
```

Les deux pods API doivent retourner une valeur égale à 1.

Effectuer plusieurs prédictions depuis l'interface web, puis vérifier la métrique suivante :

```promql
predictions_total
```

En cas de problème, consulter les logs d'Alloy :

```powershell
kubectl logs deployment/alloy -n monitoring
```

### 5. Importation du dashboard

Dans Grafana Cloud, accéder à Dashboards, puis sélectionner l'option d'importation.

Importer le fichier `monitoring/dashboard-sentiment.json` et sélectionner la source de données Prometheus de votre instance si nécessaire.

Le dashboard « Supervision de l'API Sentiment » contient onze KPI répartis en trois catégories.

| Catégorie | KPI |
|---|---|
| Technique | Latence p95 des prédictions |
| Technique | Taux d'erreur |
| Technique | Disponibilité de l'API |
| Technique | Utilisation du CPU par pod |
| Technique | Utilisation de la mémoire par pod |
| Machine Learning | Confiance moyenne |
| Machine Learning | Distribution de la confiance |
| Machine Learning | Version du modèle utilisé |
| Machine Learning | Répartition des prédictions par version |
| Métier | Nombre de prédictions |
| Métier | Proportion de prédictions positives |

Effectuer plusieurs prédictions pour alimenter le dashboard.

### 6. Vérification du changement de version du modèle

Déployer temporairement le modèle v2 :

```powershell
kubectl set env deployment/api MODEL_VERSION=v2 -n sentiment
kubectl rollout status deployment/api -n sentiment
Invoke-RestMethod http://localhost:8000/health
```

Effectuer plusieurs prédictions en laissant le temps à Alloy de collecter les métriques.

Vérifier la version du modèle et la répartition des prédictions par version dans le dashboard.

Revenir à la version définie dans le ConfigMap (v1) :

```powershell
kubectl set env deployment/api MODEL_VERSION- -n sentiment
kubectl rollout status deployment/api -n sentiment
Invoke-RestMethod http://localhost:8000/health
```

### 7. Configuration de l'alerte

Dans Grafana Cloud, accéder à Alerts & IRM.

Créer un Contact point nommé `Sentiment API - Email` avec l'intégration Email et renseigner votre adresse e-mail.

Envoyer une notification de test pour vérifier la configuration.

Créer ensuite une règle d'alerte avec la requête PromQL suivante :

```promql
histogram_quantile(
  0.95,
  sum by (le) (
    rate(http_request_duration_seconds_bucket{route="/predict"}[5m])
  )
) * 1000
```

Utiliser le type de requête Instant et les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Nom | Latence p95 élevée |
| Condition | Is above 500 |
| Folder | Sentiment API |
| Evaluation group | sentiment-api |
| Evaluation interval | 1m |
| Pending period | 1m |
| Keep firing for | 0s |
| Contact point | Sentiment API - Email |

Associer la règle d'alerte au panel « Latence p95 des prédictions » du dashboard.

Le fichier `monitoring/alert-rules.yaml` contient la configuration exportée de cette règle au format File Provisioning.

Ce fichier sert de référence pour recréer la règle dans Grafana Cloud. Les identifiants de la source de données et du dashboard peuvent varier selon l'instance utilisée.

### 8. Simulation d'une latence élevée

Ajouter une latence artificielle de 800 ms :

```powershell
kubectl set env deployment/api FAULT_LATENCY_MS=800 -n sentiment
kubectl rollout status deployment/api -n sentiment
```

Envoyer des requêtes en continu :

```powershell
while ($true) {
    Invoke-RestMethod -Uri "http://localhost:8000/predict" -Method Post -ContentType "application/json" -Body '{"text":"Ce film est vraiment magnifique"}' | Out-Null
    Start-Sleep -Seconds 1
}
```

Vérifier dans Grafana Cloud :

- La latence p95 dépasse 500 ms.
- L'alerte passe à l'état Pending (en attente).
- Après une minute de dépassement continu du seuil, l'alerte passe à l'état Firing (déclenchée).
- Une notification est reçue par e-mail.

### 9. Retour à un fonctionnement normal

Arrêter la boucle de requêtes avec `Ctrl+C`.

Supprimer la latence artificielle pour revenir à la valeur définie dans le ConfigMap :

```powershell
kubectl set env deployment/api FAULT_LATENCY_MS- -n sentiment
kubectl rollout status deployment/api -n sentiment
```

Relancer la boucle de requêtes et attendre que la latence p95 redescende sous le seuil de 500 ms.

Vérifier que la règle retrouve l'état Normal et qu'une notification Resolved (résolue) est reçue par e-mail.

Arrêter la boucle avec `Ctrl+C`.

### 10. Suppression de la supervision locale

```powershell
helm uninstall alloy -n monitoring
kubectl delete namespace monitoring
```

Ces commandes arrêtent la collecte des métriques et suppriment le Secret Kubernetes. Le dashboard et les règles d'alerte restent enregistrés dans Grafana Cloud.

Pour recréer la supervision, suivre les étapes précédentes.

## 12. Déploiement Canary et rollback (bonus)

### Prérequis

- L'application est déployée sur Kubernetes (section 10).
- La supervision avec Grafana Cloud est opérationnelle (section 11).
- Les commandes de test sont exécutées sous Windows PowerShell.

### Architecture du déploiement Canary

Les deux Deployments utilisent la même image Docker, mais chargent des modèles différents grâce à la variable `MODEL_VERSION`.

Le Service `api` distribue le trafic entre les pods portant le label `app: api`.

```mermaid
flowchart LR
    U["Utilisateur"] --> S["Service api"]
    S -->|"Environ 75 %"| V1["api-v1 : 3 pods"]
    S -->|"Environ 25 %"| V2["api-v2 : 1 pod"]
    V1 --> D["PostgreSQL"]
    V2 --> D
```

### 1. Déploiement des deux versions

Supprimer le Deployment initial pour éviter le chevauchement des sélecteurs.

```powershell
kubectl delete deployment api -n sentiment
```

Cette opération peut entraîner une courte interruption de l'API. PostgreSQL et son volume persistant sont conservés.

Déployer les deux versions :

```powershell
kubectl apply -f k8s/canary/40-api-v1-deployment.yaml
kubectl apply -f k8s/canary/42-api-v2-deployment.yaml

kubectl rollout status deployment/api-v1 -n sentiment
kubectl rollout status deployment/api-v2 -n sentiment

kubectl get deployments -n sentiment
kubectl get pods -n sentiment
```

Le Deployment `api-v1` doit disposer de trois pods et le Deployment `api-v2` d'un pod.

### 2. Vérification de la répartition du trafic

Envoyer 200 requêtes à l'API :

```powershell
$results = 1..200 | ForEach-Object {
    Invoke-RestMethod -Uri "http://localhost:8000/predict" `
        -Method Post `
        -ContentType "application/json" `
        -DisableKeepAlive `
        -Body '{"text":"Ce film est vraiment magnifique"}'
    Start-Sleep -Seconds 1
}
```

Calculer la répartition des prédictions :

```powershell
$results | Group-Object model_version |
    Select-Object Name, Count, @{
        Name="Pourcentage"
        Expression={"$([math]::Round($_.Count / $results.Count * 100, 2))%"}
    }
```

La répartition attendue est d'environ 75 % pour v1 et 25 % pour v2. Elle peut varier selon les requêtes.

### 3. Suivi des KPI dans Grafana

Importer le dashboard actualisé depuis `monitoring/dashboard-sentiment.json` si nécessaire.

Observer les indicateurs suivants :

- Répartition des prédictions par version.
- Confiance moyenne par version.

La confiance moyenne par version est calculée avec la requête PromQL suivante :

```promql
100 * sum by (model_version) (rate(prediction_confidence_sum[5m]))
/ sum by (model_version) (rate(prediction_confidence_count[5m]))
```

Une confiance plus élevée ne signifie pas nécessairement une meilleure précision du modèle.

### 4. Rollback vers la version v1

Réduire le nombre de réplicas de la version v2 à zéro :

```powershell
kubectl scale deployment api-v2 --replicas=0 -n sentiment
kubectl get deployments -n sentiment
kubectl get pods -n sentiment
```

Envoyer 100 nouvelles requêtes :

```powershell
$rollbackResults = 1..100 | ForEach-Object {
    Invoke-RestMethod -Uri "http://localhost:8000/predict" `
        -Method Post `
        -ContentType "application/json" `
        -DisableKeepAlive `
        -Body '{"text":"Ce film est vraiment magnifique"}'
    Start-Sleep -Seconds 1
}

$rollbackResults | Group-Object model_version |
    Select-Object Name, Count
```

Toutes les nouvelles prédictions doivent être réalisées par v1.

Vérifier également la répartition du trafic dans Grafana sur une période récente, après la disparition des anciennes prédictions v2 de la période sélectionnée.

Pour réactiver le Canary :

```powershell
kubectl scale deployment api-v2 --replicas=1 -n sentiment
kubectl rollout status deployment/api-v2 -n sentiment
```

### 5. Retour à l'architecture initiale

Supprimer les deux Deployments Canary et restaurer le Deployment initial :

```powershell
kubectl delete deployment api-v1 api-v2 -n sentiment
kubectl apply -f k8s/40-api-deployment.yaml
kubectl rollout status deployment/api -n sentiment
kubectl get deployments -n sentiment
```

L'API retrouve son architecture initiale avec deux pods utilisant le modèle v1. Le Service, PostgreSQL et les données persistantes sont conservés.

Cette opération peut entraîner une courte interruption de l'API.

Les manifests Canary sont conservés dans un dossier séparé afin de ne pas modifier le déploiement standard de l'application.

---

## 13. Scan de sécurité avec Trivy

Trivy permet de détecter les vulnérabilités présentes dans
les images Docker avant leur publication sur GHCR.

### 1. Configuration du pipeline

Le scan de sécurité est intégré dans le fichier
`.github/workflows/ci.yml` avec Trivy 0.77.0.

```mermaid
flowchart LR
    A[Lint et tests] --> B[Build Docker]
    B --> C[Scan Trivy]
    C --> D{Vulnérabilité critique ?}
    D -->|Non| E[Publication GHCR]
    D -->|Oui| F[Blocage du pipeline]
```

Deux contrôles sont effectués :

| Étape | Objectif |
|---|---|
| Trivy vulnerability report | Afficher les vulnérabilités HIGH et CRITICAL |
| Trivy security gate | Bloquer le pipeline en présence de vulnérabilités CRITICAL |

La publication sur GHCR est effectuée uniquement lors
d'un push et si tous les contrôles réussissent.

### 2. Scan de sécurité en local

Récupérer l'image Docker de Trivy :

```powershell
docker pull aquasec/trivy:0.77.0
```

Analyser les vulnérabilités HIGH et CRITICAL de l'image
de l'application publiée sur GHCR :

```powershell
docker run --rm `
  -v trivy-cache:/root/.cache/ `
  aquasec/trivy:0.77.0 image `
  --scanners vuln `
  --severity HIGH,CRITICAL `
  ghcr.io/quyhuongho/projet-cloud-sentiment:1.0.0
```

### 3. Vérification du mécanisme de blocage

Utiliser une ancienne image Docker pour tester la détection
des vulnérabilités critiques :

```powershell
docker run --rm `
  -v trivy-cache:/root/.cache/ `
  aquasec/trivy:0.77.0 image `
  --image-src remote `
  --scanners vuln `
  --severity CRITICAL `
  --exit-code 1 `
  python:3.8-slim

$LASTEXITCODE
```

| Code de sortie | Signification |
|---|---|
| 0 | Aucune vulnérabilité critique détectée |
| 1 | Échec du contrôle de sécurité |

Lors du test, Trivy a détecté neuf vulnérabilités critiques
dans cette image.

Le test a également été réalisé dans GitHub Actions sur
une branche dédiée `test/trivy-block`, sans modifier
l'image de l'application.

### 4. Vérification du pipeline

Dans l'onglet **Actions** du dépôt GitHub, vérifier que :

- Le scan est exécuté après la construction de l'image.
- La publication est bloquée si une vulnérabilité critique
  est détectée.
- L'image est publiée sur GHCR lors d'un push si tous
  les contrôles réussissent.

L'absence de vulnérabilités critiques ne signifie pas
que l'image ne contient aucune vulnérabilité.

---


## 14. Définition et suivi d'un SLO

### 1. Définition du SLO

Le SLO porte sur les requêtes POST `/predict`.

| Indicateur | Valeur |
|---|---|
| SLI | Pourcentage de requêtes HTTP 200 traitées en 500 ms maximum |
| SLO | 99 % |
| Fenêtre glissante | 30 jours |
| Budget d'erreur | 1 % |

Le label `status` a été ajouté à la métrique `http_request_duration_seconds` pour prendre en compte le statut HTTP et le temps de réponse.

### 2. Configuration dans Grafana Cloud

Dans **Alerts & IRM → SLO → Create SLO**, sélectionner la source de données Prometheus et le mode Ratio.

**Success metric :**

```promql
http_request_duration_seconds_bucket{
  route="/predict",
  method="POST",
  status="200",
  le="0.5"
}
```

**Total metric :**

```promql
http_request_duration_seconds_count{
  route="/predict",
  method="POST",
  status!=""
}
```

Laisser le champ Grouping vide pour agréger les métriques de tous les pods.

Configurer les paramètres suivants :

- Time window : 30 days
- Target : 99 %
- Name : Sentiment API - Predict SLO
- Dashboard : Default SLO dashboard
- Folder : Grafana SLO
- SLO alert rules : désactivées

Enregistrer le SLO avec **Save and view SLO**.

### 3. Validation du SLO

Générer des requêtes vers l'API depuis PowerShell :

```powershell
$body = @{
    text = "Ce film est vraiment magnifique"
} | ConvertTo-Json

while ($true) {
    Invoke-RestMethod `
        -Uri "http://localhost:8000/predict" `
        -Method Post `
        -ContentType "application/json" `
        -Body $body `
        -DisableKeepAlive

    Start-Sleep -Seconds 1
}
```

En fonctionnement normal, le SLI atteint 100 % et le budget d'erreur reste intact.

Simuler une latence de 800 ms depuis un autre terminal :

```powershell
kubectl set env deployment/api FAULT_LATENCY_MS=800 -n sentiment
kubectl rollout status deployment/api -n sentiment
```

Observer la diminution du SLI, la consommation du budget d'erreur et l'augmentation du Burn Rate dans le dashboard SLO.

### 4. Rétablissement du service

Supprimer la latence simulée :

```powershell
kubectl set env deployment/api FAULT_LATENCY_MS- -n sentiment
kubectl rollout status deployment/api -n sentiment
kubectl get pods -n sentiment
Invoke-RestMethod http://localhost:8000/health
```

### 5. Résultats

| Indicateur | Normal | Dégradé | Rétabli |
|---|---:|---:|---:|
| SLI à court terme | 100 % | 0 % | 100 % |
| SLI sur la fenêtre du SLO | 100 % | 77,9 % | 76,9 % |
| Budget d'erreur restant | 100 % | -2109 % | -2206 % |
| Burn Rate | 0 | 100 | 0 |

Après le rétablissement, le SLI à court terme revient à 100 % et le Burn Rate revient à 0.

Le SLI sur la fenêtre du SLO reste inférieur à l'objectif, car les requêtes non conformes sont toujours prises en compte dans la fenêtre glissante de 30 jours.

Les résultats correspondent aux données disponibles pendant le test et non à une période complète de 30 jours.

> Le SLO a été testé pendant la période d'essai de Grafana Cloud. Sa disponibilité après le passage à l'offre Free reste à vérifier.

## 15. Autoscaling avec HPA

Le Horizontal Pod Autoscaler (HPA) adapte automatiquement le nombre de pods de l'API en fonction de l'utilisation du CPU.

### 1. Installation de Metrics Server

```powershell
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
```

Pour le cluster local Docker Desktop :

```powershell
$patch = '[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'

$patch | Set-Content -Encoding ascii "$env:TEMP\metrics-server-patch.json"

kubectl patch deployment metrics-server -n kube-system --type=json --patch-file "$env:TEMP\metrics-server-patch.json"

kubectl rollout status deployment/metrics-server -n kube-system --timeout=180s
```

L'option `--kubelet-insecure-tls` est utilisée uniquement pour l'environnement local.

Vérification :

```powershell
kubectl top nodes
kubectl top pods -n sentiment
```

### 2. Configuration du HPA

Le fichier `k8s/hpa/60-api-hpa.yaml` définit les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Deployment cible | api |
| Nombre minimum de pods | 2 |
| Nombre maximum de pods | 10 |
| CPU request par pod | 100m |
| Cible CPU | 70 % du CPU request |

```powershell
kubectl apply -f k8s/hpa/60-api-hpa.yaml
kubectl get hpa -n sentiment
```

### 3. Validation sous charge

Création d'un pod pour générer des requêtes en parallèle :

```powershell
kubectl run load-generator -n sentiment --image=curlimages/curl:8.12.1 --restart=Never --command -- sleep 3600

kubectl wait --for=condition=Ready pod/load-generator -n sentiment --timeout=120s

kubectl exec -it load-generator -n sentiment -- sh
```

Dans le pod :

```sh
for i in $(seq 1 10); do
  while true; do
    curl -s -o /dev/null \
      -H 'Content-Type: application/json' \
      -d '{"text":"Ce film est vraiment magnifique"}' \
      http://api:8000/predict
  done &
done
wait
```

Dans un autre terminal :

```powershell
kubectl get hpa -n sentiment -w
```

Vérification des pods :

```powershell
kubectl top pods -n sentiment
kubectl get pods -n sentiment
```

### 4. Arrêt de la charge

```powershell
kubectl delete pod load-generator -n sentiment
```

Le HPA réduit automatiquement le nombre de pods après une période de stabilisation d'environ cinq minutes.

```powershell
kubectl get hpa -n sentiment
kubectl get pods -n sentiment
Invoke-RestMethod http://localhost:8000/health
```

### 5. Résultats

| Situation | Utilisation CPU | Nombre de pods API |
|---|---:|---:|
| Fonctionnement normal | 5 % | 2 |
| Début de la charge | 478 % | 2 |
| Scale-up | 441 % | 4 |
| Scale-up | 322 % | 8 |
| Charge maximale observée à 10 pods | 269 % | 10 |
| Après arrêt de la charge | 3 % | 2 |

Le HPA augmente automatiquement le nombre de pods de 2 à 10 sous charge, puis revient à 2 pods après l'arrêt de la charge.

La cible CPU reste dépassée lorsque le nombre maximal de pods est atteint.

### 6. Désactivation du HPA

Pour revenir à un déploiement avec un nombre fixe de pods :

```powershell
kubectl delete -f k8s/hpa/60-api-hpa.yaml
kubectl scale deployment/api -n sentiment --replicas=2
```

Le HPA doit également être désactivé avant de réaliser le déploiement Canary, qui utilise deux Deployments distincts.

## 16. Déploiement avec Helm

Le Chart Helm permet de simplifier le déploiement, la configuration et la mise à jour de l'application sur Kubernetes.

### 1. Structure du Chart

Le Chart est disponible dans le dossier `helm/sentiment/`.

```text
helm/sentiment/
├── Chart.yaml
├── values.yaml
└── templates/
    ├── api-configmap.yaml
    ├── api-deployment.yaml
    ├── api-hpa.yaml
    ├── api-service.yaml
    ├── postgres-deployment.yaml
    ├── postgres-pvc.yaml
    └── postgres-service.yaml
```

Les principaux paramètres sont regroupés dans `values.yaml`.

| Paramètre | Valeur par défaut |
|---|---|
| Nombre de pods API | 2 |
| Image API | ghcr.io/quyhuongho/projet-cloud-sentiment:sha-bfdb984 |
| Version du modèle | v1 |
| Type de Service API | LoadBalancer |
| Stockage PostgreSQL | 1Gi |
| Secret existant | postgres-secret |
| HPA | Désactivé |

Le HPA peut être activé si Metrics Server est disponible dans le cluster.

### 2. Validation du Chart

```powershell
helm lint ./helm/sentiment
helm template sentiment ./helm/sentiment --namespace sentiment-helm
```

Vérification des manifestes avec le HPA activé :

```powershell
helm template sentiment ./helm/sentiment --namespace sentiment-helm --set autoscaling.enabled=true
```

### 3. Préparation du namespace et du Secret

Le déploiement Helm est testé dans un namespace séparé afin de conserver le déploiement principal.

```powershell
kubectl create namespace sentiment-helm
```

Saisie du mot de passe PostgreSQL :

```powershell
$securePassword = Read-Host "PostgreSQL password" -AsSecureString
$password = [System.Net.NetworkCredential]::new("", $securePassword).Password
```

Pour ce test local, utiliser un mot de passe fort composé de lettres et de chiffres afin d'éviter les problèmes d'encodage dans l'URL de connexion.

```powershell
kubectl create secret generic postgres-secret -n sentiment-helm `
  --from-literal="POSTGRES_USER=sentiment" `
  --from-literal="POSTGRES_PASSWORD=$password" `
  --from-literal="POSTGRES_DB=sentiment" `
  --from-literal="DATABASE_URL=postgresql+psycopg://sentiment:${password}@postgres:5432/sentiment"

Remove-Variable password, securePassword
```

Le Secret est créé en dehors du Chart afin de ne pas stocker les identifiants dans le dépôt Git.

### 4. Installation avec Helm

```powershell
helm install sentiment ./helm/sentiment `
  --namespace sentiment-helm `
  --set api.service.type=ClusterIP `
  --wait --timeout 300s
```

Le Service ClusterIP permet d'éviter un conflit avec le déploiement principal accessible sur le port 8000.

Vérification du déploiement :

```powershell
helm list -n sentiment-helm
kubectl get pods -n sentiment-helm
kubectl get svc -n sentiment-helm
kubectl get pvc -n sentiment-helm
```

### 5. Validation fonctionnelle

Dans un premier terminal :

```powershell
kubectl port-forward svc/api 8001:8000 -n sentiment-helm
```

Dans un second terminal :

```powershell
Invoke-RestMethod http://localhost:8001/health

Invoke-RestMethod `
  -Uri http://localhost:8001/predict `
  -Method Post `
  -ContentType "application/json" `
  -Body '{"text":"Ce film est vraiment magnifique"}' | Format-Table
```

L'application est également accessible à l'adresse http://localhost:8001.

### 6. Mise à jour avec Helm Upgrade

Passage du modèle v1 au modèle v2 :

```powershell
helm upgrade sentiment ./helm/sentiment `
  --namespace sentiment-helm `
  --reuse-values `
  --set api.config.modelVersion=v2 `
  --wait --timeout 300s
```

```powershell
helm history sentiment -n sentiment-helm
kubectl get pods -n sentiment-helm
```

Une annotation `checksum/config` dans le Deployment permet de déclencher le renouvellement des pods lorsque la ConfigMap est modifiée.

Après la mise à jour, arrêter le port-forward précédent avec `Ctrl+C` et le relancer.

```powershell
kubectl port-forward svc/api 8001:8000 -n sentiment-helm
```

Dans un autre terminal :

```powershell
Invoke-RestMethod http://localhost:8001/health | Format-Table

Invoke-RestMethod `
  -Uri http://localhost:8001/predict `
  -Method Post `
  -ContentType "application/json" `
  -Body '{"text":"Ce film est vraiment magnifique"}' | Format-Table
```

### 7. Retour à la configuration initiale

```powershell
helm rollback sentiment 1 -n sentiment-helm --wait --timeout 300s
helm history sentiment -n sentiment-helm
```

Relancer le port-forward après le remplacement des pods, puis vérifier le retour au modèle v1.

```powershell
Invoke-RestMethod http://localhost:8001/health
```

### 8. Résultats

| Révision | Opération | Modèle | Résultat |
|---|---|---|---|
| 1 | Helm Install | v1 | Succès |
| 2 | Helm Upgrade | v2 | Succès |
| 3 | Helm Rollback | v1 | Succès |

Le Chart permet de déployer, de mettre à jour et de restaurer la configuration de l'application sans modifier directement les manifestes Kubernetes.

### 9. Problèmes rencontrés

| Problème | Cause | Résolution |
|---|---|---|
| Redémarrage des conteneurs API au démarrage | PostgreSQL n'était pas encore disponible | Redémarrage automatique des conteneurs par Kubernetes |
| Erreur de connexion après Helm Upgrade | Le port-forward précédent était associé à un ancien pod | Arrêt et relance du port-forward |

### 10. Nettoyage de l'environnement de test

Arrêter le port-forward avec `Ctrl+C`.

```powershell
helm uninstall sentiment -n sentiment-helm
kubectl delete namespace sentiment-helm
```

Attention : ces commandes suppriment également le stockage et les données PostgreSQL de l'environnement de test.

Vérification du déploiement principal :

```powershell
kubectl get pods -n sentiment
kubectl get hpa -n sentiment
Invoke-RestMethod http://localhost:8000/health
```

Le déploiement principal reste opérationnel après la suppression de l'environnement de test.

---

## 17. Petit glossaire

| Terme | Définition |
|---|---|
| API | Application accessible par des requêtes HTTP |
| Route | Adresse permettant d'accéder à une fonctionnalité de l'API |
| Image Docker | Ensemble contenant l'application et ses dépendances |
| Conteneur | Instance d'une image en cours d'exécution ou arrêtée |
| Pipeline CI/CD | Suite d'étapes automatisées pour tester et livrer l'application |
| GHCR | Registre d'images de conteneurs de GitHub |
| Namespace | Espace permettant de regrouper les ressources Kubernetes |
| Pod | Plus petite unité de déploiement dans Kubernetes |
| Deployment | Ressource qui gère les replicas et les mises à jour des pods |
| Service | Point d'accès stable vers les pods |
| ConfigMap | Ressource contenant la configuration non confidentielle |
| Secret | Ressource contenant des données sensibles |
| PVC | Demande de stockage persistant |
| Readiness probe | Vérification de la disponibilité d'un pod pour recevoir du trafic |
| Liveness probe | Vérification du fonctionnement d'un conteneur |
| Requests | Ressources demandées pour le placement d'un pod |
| Limits | Limites de ressources d'un conteneur |
| Métrique | Valeur mesurable permettant de suivre le fonctionnement du système |
| Helm | Outil de gestion des applications Kubernetes |
| Grafana Alloy | Agent de collecte et de transmission des métriques |
| Prometheus | Système de collecte et de stockage de métriques |
| PromQL | Langage de requête des métriques Prometheus |
| KPI | Indicateur clé de performance |
| Dashboard | Tableau de bord de visualisation des métriques |
| Latence p95 | Temps de réponse sous lequel se situent environ 95 % des requêtes |
| RBAC | Gestion des permissions d'accès aux ressources Kubernetes |
| Remote Write | Mécanisme de transmission des métriques vers un serveur distant |
| Contact point | Destination des notifications d'alerte |
---

Les modèles ont été entraînés sur le jeu de données [Allociné](https://huggingface.co/datasets/tblard/allocine), composé d'avis de films en français. Le script d'entraînement est disponible dans le dossier `training/`.