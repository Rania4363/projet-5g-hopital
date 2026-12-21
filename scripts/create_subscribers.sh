#!/usr/bin/env bash
set -euo pipefail

START="${1:-1}"
END="${2:-50}"
PREFIX="999700000000"
CONFIG="$HOME/projets-5g/configs-local/ue-local.yaml"

if ! [[ "$START" =~ ^[0-9]+$ && "$END" =~ ^[0-9]+$ ]] ||
   (( START < 1 || END > 999 || START > END )); then
    echo "Usage : $0 [début] [fin]"
    exit 1
fi

if [[ ! -f "$CONFIG" ]]; then
    echo "ERREUR : fichier de configuration introuvable."
    exit 1
fi

K=$(sed -nE "s/^key:[[:space:]]*['\"]?([a-fA-F0-9]{32})['\"]?.*/\1/p" "$CONFIG")
OPC=$(sed -nE "s/^op:[[:space:]]*['\"]?([a-fA-F0-9]{32})['\"]?.*/\1/p" "$CONFIG")

if [[ ! "$K" =~ ^[a-fA-F0-9]{32}$ ]] ||
   [[ ! "$OPC" =~ ^[a-fA-F0-9]{32}$ ]]; then
    echo "ERREUR : clés absentes ou format incorrect dans ue-local.yaml."
    unset K OPC
    exit 1
fi

for i in $(seq "$START" "$END"); do
    IMSI="${PREFIX}$(printf '%03d' "$i")"

    EXISTS=$(sudo mongosh open5gs --quiet --eval \
        "db.subscribers.countDocuments({imsi: '$IMSI'})")

    if (( EXISTS > 0 )); then
        echo "EXISTANT : $IMSI"
    else
        echo "CRÉATION : $IMSI"
        sudo open5gs-dbctl add "$IMSI" "$K" "$OPC"
    fi
done

unset K OPC
echo "Création terminée."
