#!/bin/bash
set -e

UE_DIR="$HOME/UERANSIM"
CONFIG="$HOME/projets-5g/projet-5g-hopital/configs/ueransim/mon-gnb.yaml"

if [ ! -x "$UE_DIR/build/nr-gnb" ]; then
    echo "ERREUR : UERANSIM n'est pas compilé."
    exit 1
fi

if [ ! -f "$CONFIG" ]; then
    echo "ERREUR : configuration gNB introuvable."
    exit 1
fi

echo "Démarrage du gNB..."
sudo "$UE_DIR/build/nr-gnb" -c "$CONFIG"
