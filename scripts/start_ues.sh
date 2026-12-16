#!/bin/bash
set -euo pipefail

UERANSIM="$HOME/UERANSIM"
CONFIG="$HOME/projets-5g/configs-local/ue-local.yaml"
COUNT="${1:-20}"

if [[ ! -x "$UERANSIM/build/nr-ue" ]]; then
    echo "ERREUR : nr-ue introuvable."
    exit 1
fi

if [[ ! -f "$CONFIG" ]]; then
    echo "ERREUR : configuration locale introuvable."
    exit 1
fi

if ! grep -qE "^key: *['\"]?[0-9A-Fa-f]{32}" "$CONFIG" ||
   ! grep -qE "^op: *['\"]?[0-9A-Fa-f]{32}" "$CONFIG"; then
    echo "ERREUR : clés d'authentification absentes."
    exit 1
fi

if (( COUNT < 1 || COUNT > 20 )); then
    echo "ERREUR : choisir un nombre entre 1 et 20."
    exit 1
fi

echo "Démarrage de $COUNT UE..."
sudo "$UERANSIM/build/nr-ue" \
    -c "$CONFIG" \
    -n "$COUNT" \
    -t 1000
