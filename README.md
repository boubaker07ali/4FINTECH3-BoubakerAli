# Projet DevOps – Gestion des projets

Boubaker Ali – 4FINTECH3 – ESPRIT 2026/2027

L'application (Spring Boot, Angular, MySQL) vient du dépôt fourni en cours :
[Alaa-Rami/DevOps-AppGestionDesProjets](https://github.com/Alaa-Rami/DevOps-AppGestionDesProjets).
Mon travail porte sur la chaîne qui la construit, la teste, la déploie et la surveille.

```
GitHub ─> Jenkins ─> Maven + JUnit ─> SonarQube ─> Docker Hub ─> Kubernetes (Minikube)
                                                                   ├─ frontend  (nginx + Angular)  NodePort 30080
                                                                   ├─ spring x2 (Spring Boot)      NodePort 30081
                                                                   └─ mysql     (volume persistant) ClusterIP
                         Prometheus + Grafana + Alertmanager surveillent la VM, Jenkins et Spring Boot
```

## Où trouver quoi

| Dossier / fichier | Rôle |
|---|---|
| `Jenkinsfile` | Les étapes du pipeline |
| `backend/`, `frontend/` | Le code, les tests et un `Dockerfile` chacun |
| `docker-compose.yml` | Lancer les 3 composants sans Kubernetes |
| `k8s/` | Déploiements, Services, ConfigMap, Secrets, volume |
| `monitoring/` | Prometheus, règles d'alerte, Alertmanager, tableau de bord Grafana |
| `jenkins/` | Plugins et configuration de Jenkins sous forme de fichiers |
| `scripts/` | Déploiement, test fonctionnel, données de démonstration |
| `setup/` | Installation des outils sur Ubuntu |

## Ce que j'ai changé dans l'application

- **URL du Back-End** : le Front-End appelait `http://localhost:8080` en dur. Il appelle maintenant `/api/...`,
  et nginx transmet au Back-End. Le navigateur n'a plus besoin de connaître son adresse.
- **`GET /entreprises`** : ajouté à côté de `/entreprise/all`.
- **Tests** : les tests Spring utilisent une base H2 en mémoire, donc plus besoin de MySQL pour compiler.
  Les deux tests Angular fournis échouaient, je les ai corrigés.
- **Actuator et Micrometer** : pour l'état de santé (Kubernetes) et les métriques (Prometheus).
- **Dossier `backend/backend`** : supprimé, c'était une copie du projet.

## Environnement

Ubuntu 22.04 sous WSL 2 (option 2 de l'atelier 1). J'avais commencé avec Vagrant et VirtualBox, mais Windows garde
la virtualisation matérielle sur mon PC et la VM devenait instable. `setup/` contient les scripts d'installation.

## Lancer

```bash
# Sans Kubernetes
cd backend && mvn clean package && cd ..
docker compose up -d --build          # http://localhost:8082

# Sur Kubernetes (Jenkins fait la même chose)
bash scripts/deploy.sh <utilisateur-dockerhub> <tag>
bash scripts/test-fonctionnel.sh
```

## Adresses

| Service | URL |
|---|---|
| Application | http://localhost:30080 |
| API | http://localhost:30081/entreprises |
| Jenkins | http://localhost:8080 |
| SonarQube | http://localhost:9000 (allumé seulement pendant l'analyse) |
| Prometheus / Alertmanager | http://localhost:9090 / http://localhost:9093 |
| Grafana | http://localhost:3000 |
