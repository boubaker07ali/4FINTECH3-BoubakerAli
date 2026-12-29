#!/usr/bin/env bash
# Verifie toute la chaine : Front-End -> Back-End -> MySQL
set -euo pipefail
FRONT=http://localhost:30080
BACK=http://localhost:30081
code() { curl -s -o /dev/null -w '%{http_code}' --retry 10 --retry-all-errors --retry-delay 3 "$1"; }
verifie() { if [ "$2" = "$3" ]; then echo "OK    $1"; else echo "ECHEC $1 (attendu $3, recu $2)"; exit 1; fi; }

verifie "Front-End accessible"                    "$(code $FRONT/entreprises)"      200
verifie "Back-End accessible : GET /entreprises"  "$(code $BACK/entreprises)"       200
verifie "Front-End -> Back-End : GET /api/..."    "$(code $FRONT/api/entreprises)"  200

# Ecriture puis relecture en base, en passant par le Front-End
NOM="Test-pipeline-$(date +%s)"
ID=$(curl -s -X POST -H 'Content-Type: application/json' -d "{\"nom\":\"$NOM\",\"adresse\":\"Tunis\"}" $FRONT/api/entreprise/add | sed -E 's/.*"id":([0-9]+).*/\1/')
curl -s $BACK/entreprises | grep -q "$NOM" && echo "OK    Donnee ecrite dans MySQL puis relue (id=$ID)" || { echo "ECHEC lecture en base"; exit 1; }
curl -s -X DELETE $FRONT/api/entreprise/delete/$ID && echo "OK    Donnee de test supprimee"
