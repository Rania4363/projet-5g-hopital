#!/usr/bin/env bash
set -euo pipefail

COUNT="${1:-20}"
BASE="999700000000000"

if ! [[ "$COUNT" =~ ^[0-9]+$ ]] || (( COUNT < 1 || COUNT > 20 )); then
    echo "Usage : $0 [1-20]"
    exit 1
fi

read -rsp "Clé K : " K
echo
read -rsp "Clé OPC : " OPC
echo

if [[ ! "$K" =~ ^[a-fA-F0-9]{32}$ ]] ||
   [[ ! "$OPC" =~ ^[a-fA-F0-9]{32}$ ]]; then
    echo "Format de clé invalide."
    unset K OPC
    exit 1
fi

for i in $(seq 1 "$COUNT"); do
    IMSI="${BASE}${i}"

    if sudo open5gs-dbctl showall | grep -Fq "$IMSI"; then
        echo "EXISTANT : $IMSI"
    else
        sudo open5gs-dbctl add "$IMSI" "$K" "$OPC"
    fi
done

unset K OPC
echo "Terminé."
