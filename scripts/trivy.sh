#!/usr/bin/env bash
# Usage : trivy.sh <image> <fichier-rapport>
set -euo pipefail
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache \
  aquasec/trivy:latest image --quiet --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed "$1" | tee "$2"
