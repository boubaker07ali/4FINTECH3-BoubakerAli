#!/usr/bin/env bash
# Demarre SonarQube seulement pendant l'analyse, puis l'arrete : il consomme environ 2 Go de RAM.
set -euo pipefail
case "${1:-}" in
  start)
    docker start sonarqube >/dev/null
    for i in $(seq 1 90); do
      if curl -s http://localhost:9000/api/system/status | grep -q '"status":"UP"'; then echo "SonarQube est pret"; exit 0; fi
      sleep 5
    done
    echo "SonarQube n'a pas demarre a temps"; docker logs --tail 30 sonarqube; exit 1 ;;
  stop) docker stop sonarqube >/dev/null; echo "SonarQube arrete" ;;
  *) echo "usage : sonarqube.sh start|stop"; exit 2 ;;
esac
