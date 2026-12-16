#!/usr/bin/env bash
set -euo pipefail

UERANSIM="$HOME/UERANSIM"
CONFIG="$HOME/projets-5g/configs-local/gnb-local.yaml"

if [[ ! -x "$UERANSIM/build/nr-gnb" ]]; then
    echo "Erreur : nr-gnb introuvable. Compiler UERANSIM."
    exit 1
fi

if [[ ! -f "$CONFIG" ]]; then
    echo "Erreur : configuration locale gNB introuvable : $CONFIG"
    exit 1
fi

echo "Démarrage du gNB..."
sudo "$UERANSIM/build/nr-gnb" -c "$CONFIG"
