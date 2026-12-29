#!/usr/bin/env bash
# Mon PC n'a que 8 Go de RAM : SonarQube et Kubernetes ne tiennent pas ensemble.
# Le cluster est donc mis en pause pendant l'analyse, puis repris la ou il en etait.
# start    : pause du cluster, demarre SonarQube et attend qu'il soit pret
# attendre : attend la fin du calcul de l'analyse, cote serveur
# stop     : arrete SonarQube et reprend le cluster
set -euo pipefail
case "${1:-}" in
  start)
    docker pause minikube >/dev/null 2>&1 || true
    docker start sonarqube >/dev/null
    for i in $(seq 1 120); do
      if curl -s -m 5 http://localhost:9000/api/system/status | grep -q '"status":"UP"'; then echo "SonarQube est pret"; exit 0; fi
      sleep 5
    done
    echo "SonarQube n'a pas demarre a temps"; docker logs --tail 30 sonarqube; exit 1 ;;
  attendre)
    # Maven a laisse l'adresse de la tache d'analyse dans ce fichier
    URL=$(grep '^ceTaskUrl=' backend/target/sonar/report-task.txt | cut -d= -f2-)
    for i in $(seq 1 100); do
      ETAT=$(curl -s -u "$SONAR_AUTH_TOKEN:" "$URL" | sed -E 's/.*"status":"([A-Z_]+)".*/\1/')
      echo "analyse : $ETAT"
      case "$ETAT" in SUCCESS) exit 0 ;; FAILED|CANCELED) exit 1 ;; esac
      sleep 3
    done
    exit 1 ;;
  stop)
    docker stop sonarqube >/dev/null 2>&1 || true
    docker unpause minikube >/dev/null 2>&1 || true
    echo "SonarQube arrete, cluster repris" ;;
  *) echo "usage : sonarqube.sh start|attendre|stop"; exit 2 ;;
esac
