#!/usr/bin/env bash
# Scénario E : 100M, 150M, 200M d'imagerie (UDP), 3 répétitions chacune, sous slicing (HTB 50 Mbit/s)
set -euo pipefail
cd ~/projet-5g-p3
sudo -v
for RATE in 100M 150M 200M; do
  for SUF in _r1 _r2 _r3; do
    if [ -f results/E_monitoring_${RATE}${SUF}.csv ]; then echo "== $RATE$SUF deja fait, on saute"; continue; fi
    echo "===== $RATE $SUF ====="
    ./qos/scenario_D_goulot.sh > /dev/null 2>&1
    ./qos/scenario_E_mesure.sh $RATE $SUF
    sudo tc -s class show dev ogstun > results/E_tc_${RATE}${SUF}.txt
    pgrep -f nr-gnb > /dev/null || { echo "ARRET : nr-gnb n'tourne plus"; exit 1; }
    sleep 5
  done
done
echo "Scénario E terminé"
