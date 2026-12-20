#!/usr/bin/env bash
# Scénario E : charge d'imagerie imposée (UDP, sens descendant) sous slicing (HTB), monitoring en parallèle
# Usage : ./qos/scenario_E_mesure.sh 100M _r1
set -euo pipefail
RATE=${1:?charge, ex : 100M}
SUF=${2:-}
cd ~/projet-5g-p3
NS_I=ueransim-999700000000001-imagerie-psi1
NS_M=ueransim-999700000000001-monitoring-psi2
sudo -v
for ns in $NS_I $NS_M; do sudo ip netns exec $ns ping -c 2 -W 2 10.45.0.1 >/dev/null || { echo "ARRET : $ns ne joint pas 10.45.0.1, relancer gNB/UE"; exit 1; }; done
sudo ip netns exec $NS_I iperf3 -c 10.200.0.2 -p 5201 -u -b $RATE -R -t 45 > results/E_imagerie_${RATE}${SUF}.txt 2>&1 &
PID=$!
sleep 5
sudo ip netns exec $NS_M python3 scripts/client_monitoring.py --iface uesimtun0 --server 10.45.0.1 --count 30 --out results/E_monitoring_${RATE}${SUF}.csv
wait $PID || true
echo "--- iperf3 (imagerie $RATE)"; tail -4 results/E_imagerie_${RATE}${SUF}.txt
