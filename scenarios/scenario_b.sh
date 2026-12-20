#!/bin/bash
# Scenario B : imagerie seule, debit limite avec tc/HTB sur uesimtun0 (sens montant).
# Usage (VM2) : sudo ./scenario_b.sh "5 20 50 100" 5
# Variables : SIZE_MB (defaut 100), IFACE (defaut uesimtun0), SERVER
RATES=${1:-"5 20 50 100"}
REPS=${2:-5}
SIZE_MB=${SIZE_MB:-100}
IFACE=${IFACE:-uesimtun0}
SERVER=${SERVER:-10.45.0.1}

HOME_DIR=$(getent passwd "${SUDO_USER:-$USER}" | cut -d: -f6)
CLIENT="$HOME_DIR/projet-5g-hopital/scripts/client_imagerie.py"
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HOME_DIR/projet-5g-hopital/results/scenarioB"

command -v tc >/dev/null || { echo "tc introuvable (paquet iproute2)"; exit 1; }
[ -f "$CLIENT" ] || { echo "Client introuvable : $CLIENT"; exit 1; }
ip link show "$IFACE" >/dev/null 2>&1 || { echo "$IFACE absente : lancez d'abord les UE"; exit 1; }
mkdir -p "$OUT"

cleanup() { tc qdisc del dev "$IFACE" root 2>/dev/null; }
trap cleanup EXIT INT TERM
cleanup

for R in $RATES; do
  tc qdisc add dev "$IFACE" root handle 1: htb default 10
  tc class add dev "$IFACE" parent 1: classid 1:10 htb rate "${R}mbit" ceil "${R}mbit" burst 100k cburst 100k
  echo "=== limite ${R} Mbit/s sur $IFACE ==="
  tc class show dev "$IFACE" | head -n 2
  for ((r=1;r<=REPS;r++)); do
    F="$OUT/r${R}_run${r}.csv"
    rm -f "$F"
    echo "--- repetition $r/$REPS ($(date +%H:%M:%S))"
    python3 "$CLIENT" --iface "$IFACE" --server "$SERVER" --size-mb "$SIZE_MB" --mode U --out "$F"
    sleep 3
  done
  tc qdisc del dev "$IFACE" root
done

python3 "$HERE/analyse_b.py" "$OUT"
