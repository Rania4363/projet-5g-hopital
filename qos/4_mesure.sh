#!/bin/bash
# Usage : ./4_mesure.sh C|D|E DEBIT REPETITION     ex : ./4_mesure.sh C 20M 1
# Variables : N (moniteurs, 50 par défaut), REPO (votre dépôt)
S=${1:?C, D ou E}; RATE=${2:?ex 20M}; R=${3:?1 à 5}; N=${N:-50}
REPO=${REPO:-$HOME/projet-5g-p3}
if [ "$S" = C ]; then DM=internet; DI=internet; else DM=monitoring; DI=imagerie; fi
UDP="-u -l 1200"   # UDP pour C, D et E : comparables entre eux
OUT=$REPO/results/final/${S}_${RATE}_r${R}; mkdir -p "$OUT"
ns() { printf "ueransim-99970%010d-%s-psi1" "$1" "$2"; }
NSI=$(ns 51 $DI)
sudo -v
sudo pkill -x iperf3 2>/dev/null; sleep 3   # arrête serveur et clients iperf3 restés actifs
"$(dirname "$0")/2_serveur_srv.sh" || { echo "ARRET : serveur srv"; exit 1; }
for i in $(seq 1 $N) 51; do
  if [ $i = 51 ]; then X=$NSI; else X=$(ns $i $DM); fi
  ip netns list | grep -qw "$X" || { echo "ARRET : $X absent"; exit 1; }
done
OK=0; for t in $(seq 1 20); do sudo ip netns exec $NSI ping -c 1 -W 2 10.200.0.2 >/dev/null 2>&1 && { OK=1; break; }; sleep 3; done
[ $OK = 1 ] || { echo "ARRET : serveur srv injoignable"; exit 1; }
sudo tc -s class show dev ogstun > "$OUT/tc_avant.txt"
sudo timeout 85 ip netns exec $NSI iperf3 -c 10.200.0.2 $UDP -b $RATE -R -t 75 -J > "$OUT/imagerie.json" &
sleep 5
for i in $(seq 1 $N); do
  sudo ip netns exec $(ns $i $DM) python3 $REPO/scripts/client_monitoring.py --iface uesimtun0 \
    --server 10.45.0.1 --count 120 --interval 0.5 --out "$OUT/mon_ue$i.csv" > /dev/null &
done
wait
sudo tc -s class show dev ogstun > "$OUT/tc_apres.txt"
echo "Terminé : $OUT ($(ls $OUT/mon_ue*.csv | wc -l) moniteurs)"
