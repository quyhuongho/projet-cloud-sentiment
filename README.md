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
11. [Petit glossaire](#11-petit-glossaire)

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

## 11. Petit glossaire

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

---

Les modèles ont été entraînés sur le jeu de données [Allociné](https://huggingface.co/datasets/tblard/allocine), composé d'avis de films en français. Le script d'entraînement est disponible dans le dossier `training/`.