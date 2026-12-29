#!/usr/bin/env bash
# Deploie les 3 composants sur Kubernetes. Usage : deploy.sh <utilisateur-dockerhub> <tag>
set -euo pipefail
cd "$(dirname "$0")/../k8s"

# Le cluster vient de sortir de pause : on attend que son API reponde
for i in $(seq 1 60); do kubectl get --raw=/readyz >/dev/null 2>&1 && break; sleep 3; done

# Ordre : namespace, puis Back-End (son Secret est lu par MySQL), MySQL, Front-End.
# sed remplace les deux mots DOCKERHUB_USER et IMAGE_TAG par les vraies valeurs.
for f in 00-namespace.yaml spring-deployment.yaml mysql-deployment.yaml frontend-deployment.yaml; do
  sed -e "s#DOCKERHUB_USER#$1#g" -e "s#IMAGE_TAG#$2#g" "$f" | kubectl apply -f -
done

# On attend que tous les Pods soient Ready. En cas d'echec, retour automatique a la version precedente.
for d in mysql spring frontend; do
  if ! kubectl -n devops rollout status deployment/$d --timeout=600s; then
    echo "Echec du deploiement de $d"
    kubectl -n devops get pods -o wide
    kubectl -n devops logs deployment/$d --tail=40 || true
    kubectl -n devops rollout undo deployment/$d || true
    exit 1
  fi
done
kubectl -n devops get pods,svc -o wide
