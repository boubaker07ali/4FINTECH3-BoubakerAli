#!/usr/bin/env bash
# Remplit la base avec quelques donnees pour la demonstration (une seule fois)
set -euo pipefail
API=http://localhost:30080/api
if [ "$(curl -s $API/entreprises)" != "[]" ]; then echo "Il y a deja des donnees"; curl -s $API/entreprises; echo; exit 0; fi
post() { curl -s -X POST -H 'Content-Type: application/json' -d "$2" "$API/$1" >/dev/null; }
post entreprise/add '{"nom":"Vermeg","adresse":"Les Berges du Lac, Tunis"}'
post entreprise/add '{"nom":"Sofrecom Tunisie","adresse":"Tunis"}'
post entreprise/add '{"nom":"Talan Tunisie","adresse":"Charguia, Tunis"}'
post equipe/add '{"nom":"Equipe Paiement","specialite":"Fintech"}'
post equipe/add '{"nom":"Equipe Plateforme","specialite":"DevOps"}'
post projet/add '{"sujet":"Paiement mobile"}'
post projet/add '{"sujet":"Scoring de credit"}'
curl -s $API/entreprises; echo
