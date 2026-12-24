#!/usr/bin/env bash
set -euo pipefail

NS="ueransim-999700000000001-internet-psi1"
DEV="uesimtun0"

if ! sudo ip netns list | grep -q "^${NS}"; then
    echo "ERREUR : namespace UE introuvable : ${NS}"
    exit 1
fi

if ! sudo ip netns exec "$NS" ip link show "$DEV" >/dev/null 2>&1; then
    echo "ERREUR : interface ${DEV} introuvable : ${DEV}"
    exit 1
fi

# Vérifier que les modules HTB et u32 sont disponibles
sudo modprobe sch_htb
sudo modprobe cls_u32

# Installer la hiérarchie HTB sur l'interface UE
sudo ip netns exec "$NS" tc qdisc replace dev "$DEV" root \
    handle 1: htb default 20

sudo ip netns exec "$NS" tc class replace dev "$DEV" \
    parent 1: classid 1:1 htb rate 100mbit ceil 100mbit

# Monitoring : UDP/5001, priorité supérieure
sudo ip netns exec "$NS" tc class replace dev "$DEV" \
    parent 1:1 classid 1:10 htb rate 20mbit ceil 100mbit prio 0

# Imagerie : UDP/5201, classe par défaut pour le reste
sudo ip netns exec "$NS" tc class replace dev "$DEV" \
    parent 1:1 classid 1:20 htb rate 80mbit ceil 100mbit prio 1

sudo ip netns exec "$NS" tc filter replace dev "$DEV" \
    protocol ip parent 1: prio 1 u32 \
    match ip protocol 17 0xff \
    match ip dport 5001 0xffff flowid 1:10

sudo ip netns exec "$NS" tc filter replace dev "$DEV" \
    protocol ip parent 1: prio 2 u32 \
    match ip protocol 17 0xff \
    match ip dport 5201 0xffff flowid 1:20

echo "===== QDISC ====="
sudo ip netns exec "$NS" tc -s qdisc show dev "$DEV"

echo "===== CLASSES ====="
sudo ip netns exec "$NS" tc -s class show dev "$DEV"

echo "===== FILTRES ====="
sudo ip netns exec "$NS" tc filter show dev "$DEV" parent 1:
