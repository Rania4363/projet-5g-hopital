#!/bin/bash
# UNE SÉRIE À LA FOIS : 5 répétitions d'un scénario à un débit.
# Usage : ./serie.sh C 20M [tcp]      (UDP par défaut ; "tcp" pour la série complémentaire)
# Exemples : ./serie.sh C 20M   ./serie.sh C 50M   ./serie.sh D 100M   ./serie.sh E 150M
S=${1:?C, D ou E}; RATE=${2:?ex 20M}; PROTO=${3:-udp}; REPS=${REPS:-5}
KIT=$HOME/projet-5g-p3/kit; export REPO=$HOME/projet-5g-p3; UEDIR=$HOME/ue-configs
if [ "$PROTO" = tcp ]; then MES=$REPO/kit_tcp/4_mesure_tcp.sh; ANA=$REPO/kit_tcp/5_analyse_tcp.py; FINAL=$REPO/results/final_tcp
else MES=$KIT/4_mesure.sh; ANA=$KIT/5_analyse.py; FINAL=$REPO/results/final; fi
stop() { echo; echo ">>> ARRÊT : $*"; exit 1; }
ns() { printf "ueransim-99970%010d-%s-psi1" "$1" "$2"; }
case "$S" in C|D|E) ;; *) stop "scénario C, D ou E";; esac
[ -x "$MES" ] || stop "$MES introuvable (kit TCP installé ?)"
pgrep -f "kit/tout.sh" >/dev/null && stop "tout.sh tourne encore : attendez sa fin ou arrêtez-le"
pgrep -f "tout_tcp.sh" >/dev/null && stop "tout_tcp.sh tourne encore"
[ -f "$UEDIR/mon.yaml" ] || stop "fichiers UE absents (lancez d'abord tout.sh une fois)"
sudo -v || stop "sudo"
( while kill -0 $$ 2>/dev/null; do sudo -n -v; sleep 60; done ) &
trap 'sudo tc qdisc replace dev ogstun root fq_codel 2>/dev/null' EXIT
"$KIT/2_serveur_srv.sh" >/dev/null || stop "serveur srv"
pgrep -f server_monitoring.py >/dev/null || { (cd "$REPO/scripts" && nohup python3 server_monitoring.py > "$HOME/srv_mon.log" 2>&1 &); }
sleep 2; pgrep -f server_monitoring.py >/dev/null || stop "serveur monitoring"

lancer() {   # $1 = fichier moniteurs, $2 = fichier imagerie, $3 = DNN moniteurs, $4 = DNN imagerie
  sudo pkill -x nr-ue; sudo pkill -x nr-gnb; sleep 3
  for x in $(ip netns list | awk '/^ueransim-/{print $1}'); do sudo ip netns del "$x"; done
  sudo sh -c "nohup $HOME/UERANSIM/build/nr-gnb -c $REPO/configs/p3/open5gs-gnb.yaml > $HOME/gnb.log 2>&1 &"
  sleep 5; grep -q "NG Setup procedure is successful" "$HOME/gnb.log" || stop "gNB (voir ~/gnb.log)"
  sudo sh -c "nohup $HOME/UERANSIM/build/nr-ue -c $UEDIR/$1.yaml -n 50 -t 200 > $HOME/mon.log 2>&1 &"
  sudo sh -c "nohup $HOME/UERANSIM/build/nr-ue -c $UEDIR/$2.yaml > $HOME/img.log 2>&1 &"
  echo "attente des 51 UE..."
  for t in $(seq 1 60); do
    n=0; for i in $(seq 1 50); do sudo ip netns exec $(ns $i $3) ip -4 addr show uesimtun0 2>/dev/null | grep -q inet && n=$((n+1)); done
    [ $n = 50 ] && sudo ip netns exec $(ns 51 $4) ping -c 1 -W 2 10.200.0.2 >/dev/null 2>&1 && break
    sleep 3
  done
  [ $n = 50 ] || stop "seulement $n/50 moniteurs connectés (voir ~/mon.log)"
  sudo ip netns exec $(ns 50 $3) ping -c 2 -W 2 10.45.0.1 >/dev/null || stop "moniteur 50 ne joint pas le serveur"
}

valide() {   # un essai est bon si 50 moniteurs ont répondu et si iperf3 n'a pas d'erreur
  python3 - "$1" <<'PY'
import csv, glob, json, sys
d = sys.argv[1]; f = glob.glob(d + "/mon_ue*.csv")
ok = sum(1 for x in f if any(r["lost"] == "0" for r in csv.DictReader(open(x))))
try: e = "error" in json.load(open(d + "/imagerie.json"))
except Exception: e = True
sys.exit(0 if ok == 50 else 1)
PY
}

if [ "$S" = C ]; then CONF=C; DM=internet; DI=internet; FM=mon-internet; FI=img-internet
else CONF=DE; DM=monitoring; DI=imagerie; FM=mon; FI=img; fi
# Ne redémarre gNB et UE que si la configuration actuelle n'est pas la bonne
if [ "$(cat $UEDIR/.etat 2>/dev/null)" = "$CONF" ] && pgrep -x nr-gnb >/dev/null && [ "$(pgrep -cx nr-ue)" = 2 ] \
   && sudo ip netns exec $(ns 50 $DM) ping -c 1 -W 2 10.45.0.1 >/dev/null 2>&1 \
   && sudo ip netns exec $(ns 51 $DI) ping -c 1 -W 2 10.200.0.2 >/dev/null 2>&1; then
  echo "UE déjà prêts (configuration $CONF)"
else
  lancer $FM $FI $DM $DI; echo $CONF > $UEDIR/.etat
fi
if [ "$S" = C ]; then "$KIT/3_goulot.sh" C >/dev/null || stop "goulot"; else "$KIT/3_goulot.sh" D >/dev/null || stop "goulot"; fi
for r in $(seq 1 $REPS); do
  D=$FINAL/${S}_${RATE}_r$r; [ -f "$D/.ok" ] && { echo "essai $r déjà fait"; continue; }
  rm -rf "$D"; echo "== $S $RATE ($PROTO) essai $r/$REPS  $(date +%H:%M)"
  for tent in 1 2 3; do
    "$MES" $S $RATE $r && break
    [ $tent = 3 ] && stop "mesure impossible après 3 tentatives"
    echo "mesure impossible (tentative $tent/3) : redémarrage des UE puis nouvel essai"
    rm -rf "$D"; sleep 20; rm -f $UEDIR/.etat
    lancer $FM $FI $DM $DI; echo $CONF > $UEDIR/.etat
    "$KIT/3_goulot.sh" $( [ "$S" = C ] && echo C || echo D ) >/dev/null
  done
  valide "$D" || { echo "essai incomplet : UE redémarrés avant l'arrêt"; rm -f $UEDIR/.etat; stop "essai $S $RATE r$r (un moniteur n'a reçu aucune réponse)"; }
  touch "$D/.ok"; sleep 5
done
python3 "$ANA" "$FINAL" | awk -v p="${S}_${RATE}_" 'NR==1 || index($0,p)==1'
echo ">>> SÉRIE $S $RATE ($PROTO) TERMINÉE. Résultats : $FINAL"
