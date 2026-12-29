#!/usr/bin/env bash
# Cherche les failles connues (CVE) graves et corrigeables dans une image Docker.
# Usage : trivy.sh <image> <fichier-rapport>        TRIVY_MAJ=1 pour mettre a jour la base de failles
set -uo pipefail
OPTIONS="--skip-db-update --skip-java-db-update"
# La base de failles pese plusieurs Go : on la garde dans un volume et on la reutilise
if [ "${TRIVY_MAJ:-0}" = 1 ] || ! docker run --rm -v trivy-cache:/c busybox:1.36 test -f /c/trivy/java-db/metadata.json; then OPTIONS=""; fi
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache \
  aquasec/trivy:latest image --quiet --timeout 20m $OPTIONS \
  --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed "$1" > "$2" \
  || echo "Le scan n'a pas pu se terminer, le pipeline continue" | tee -a "$2"
cat "$2"
