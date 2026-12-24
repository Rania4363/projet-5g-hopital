#!/bin/bash
# À lancer APRÈS les 9 séries (dernière : E 200M) : preuves, netem, scripts dans qos/, statistiques, zip.
KIT=$HOME/projet-5g-p3/kit; export REPO=$HOME/projet-5g-p3; PROTO=${1:-udp}   # ./fin.sh tcp  pour la série TCP
if [ "$PROTO" = tcp ]; then FINAL=$REPO/results/final_tcp; DIRZ=final_tcp; ANA=$REPO/kit_tcp/5_analyse_tcp.py; ZIP=$HOME/resultats_P3_tcp.zip
else FINAL=$REPO/results/final; DIRZ=final; ANA=$KIT/5_analyse.py; ZIP=$HOME/resultats_P3.zip; fi
stop() { echo; echo ">>> ARRÊT : $*"; exit 1; }
ns() { printf "ueransim-99970%010d-%s-psi1" "$1" "$2"; }
sudo -v || stop "sudo"
M=$(ns 1 monitoring); I=$(ns 51 imagerie)
sudo ip netns exec $M ip -br addr | grep -q uesim || stop "UE en configuration slicing absents : lancez d'abord ./serie.sh E 100M (ou D)"
preuves() {   # preuves demandées : deux slices distinctes, profils QoS, règles tc (sans aucune clé)
  { echo "=== $(date)"
    echo "--- Slices, DNN, 5QI, ARP, AMBR de l'abonné 001"
    mongosh open5gs --quiet --eval 'printjson(db.subscribers.findOne({imsi:"999700000000001"},{_id:0,imsi:1,slice:1}))'
    echo "--- Adresses : UE moniteur 1 (slice monitoring) et UE imagerie 51 (slice imagerie)"
    sudo ip netns exec $(ns 1 monitoring) ip -br addr; sudo ip netns exec $(ns 51 imagerie) ip -br addr
    echo "--- Configuration Open5GS (PLMN, TAC, SST, DNN, pools)"
    sudo grep -nE "sst|sd:|dnn|subnet|plmn|mcc|mnc|tac" /etc/open5gs/amf.yaml /etc/open5gs/smf.yaml /etc/open5gs/upf.yaml /etc/open5gs/nssf.yaml
    echo "--- Règles tc (goulot de 50 Mbit/s, classes HTB, filtre)"
    sudo tc class show dev ogstun; sudo tc filter show dev ogstun
  } > "$FINAL/preuves_slices.txt" 2>&1
}

"$KIT/3_goulot.sh" D >/dev/null && preuves
echo "== preuves : $FINAL/preuves_slices.txt"
{ echo "--- sans délai"; sudo tc qdisc replace dev ogstun root fq_codel
  sudo ip netns exec $M ping -c 5 10.45.0.1
  echo "--- netem delay 20ms"; sudo tc qdisc replace dev ogstun root netem delay 20ms
  sudo tc qdisc show dev ogstun; sudo ip netns exec $M ping -c 5 10.45.0.1; } | tee "$FINAL/netem.txt"
sudo tc qdisc replace dev ogstun root fq_codel
mkdir -p "$REPO/qos" && cp "$KIT"/1_fichiers_ue.py "$KIT"/2_serveur_srv.sh "$KIT"/3_goulot.sh "$KIT"/4_mesure.sh "$KIT"/5_analyse.py "$KIT"/tout.sh "$REPO/qos/"
python3 "$ANA" "$FINAL"
(cd "$REPO/results" && zip -q -r "$ZIP" $DIRZ) || echo "zip absent : sudo apt install -y zip"
echo ">>> TERMINÉ. Envoyez-moi $ZIP"
