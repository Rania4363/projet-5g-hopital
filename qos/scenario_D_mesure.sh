#!/usr/bin/env bash
# Une répétition de D : imagerie (300 Mo, mode D) + monitoring (30 mesures), sous goulot commun
# Usage : ./qos/scenario_D_mesure.sh _r2
set -euo pipefail
SUF=${1:-}
cd ~/projet-5g-p3
NS_I=ueransim-999700000000001-imagerie-psi1
NS_M=ueransim-999700000000001-monitoring-psi2
sudo -v
for ns in $NS_I $NS_M; do sudo ip netns exec $ns ping -c 2 -W 2 10.45.0.1 >/dev/null || { echo "ARRET : $ns ne joint pas 10.45.0.1, relancer gNB/UE"; exit 1; }; done
sudo ip netns exec $NS_I python3 scripts/client_imagerie.py --iface uesimtun0 --server 10.45.0.1 --port 5002 --size-mb 300 --mode D --out results/D_imagerie_avec_monitoring_goulot50$SUF.csv &
PID=$!
sleep 5
sudo ip netns exec $NS_M python3 scripts/client_monitoring.py --iface uesimtun0 --server 10.45.0.1 --count 30 --out results/D_monitoring_avec_imagerie_goulot50$SUF.csv
wait $PID
