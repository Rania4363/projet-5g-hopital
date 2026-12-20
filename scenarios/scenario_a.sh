#!/bin/bash
# Scenario A : monitoring seul.
# Usage (depuis VM2) : sudo ./scenario_a.sh "1 10 20 50" 5
# Variables : COUNT (paquets par moniteur), INTERVAL (s), SERVER
NS=${1:-"1 10 20 50"}
REPS=${2:-5}
COUNT=${COUNT:-120}
INTERVAL=${INTERVAL:-0.5}
SERVER=${SERVER:-10.45.0.1}

HOME_DIR=$(getent passwd "${SUDO_USER:-$USER}" | cut -d: -f6)
CLIENT="$HOME_DIR/projet-5g-hopital/scripts/client_monitoring.py"
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HOME_DIR/projet-5g-hopital/results/scenarioA"
DUR=$(python3 -c "print(int($COUNT*$INTERVAL)+5)")

[ -f "$CLIENT" ] || { echo "Client introuvable : $CLIENT"; exit 1; }
mkdir -p "$OUT"

for N in $NS; do
  for ((i=0;i<N;i++)); do
    ip link show "uesimtun$i" >/dev/null 2>&1 || { echo "uesimtun$i absente : il faut au moins $N UE connectes"; exit 1; }
  done
done

for N in $NS; do
  for ((r=1;r<=REPS;r++)); do
    D="$OUT/n${N}_run${r}"
    mkdir -p "$D"
    echo "=== $N moniteurs, repetition $r/$REPS ($(date +%H:%M:%S)) ==="
    vmstat 1 "$DUR" > "$D/cpu.txt" &
    for ((i=0;i<N;i++)); do
      DELAY=$(awk "BEGIN{print $i*$INTERVAL/$N}")
      ( sleep "$DELAY"; python3 "$CLIENT" --iface "uesimtun$i" --server "$SERVER" \
          --count "$COUNT" --interval "$INTERVAL" --out "$D/mon_ue$i.csv" > "$D/mon_ue$i.log" 2>&1 ) &
    done
    wait
    sleep 5
  done
done

python3 "$HERE/analyse_a.py" "$OUT"
