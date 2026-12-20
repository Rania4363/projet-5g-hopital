#!/usr/bin/env bash
# Scénario D : même goulot (50 Mbit/s) sur ogstun, avec deux classes HTB, une par slice
set -euo pipefail
DEV=ogstun
TOTAL=${1:-50mbit}
sudo modprobe sch_htb
sudo modprobe cls_u32
sudo tc qdisc del dev $DEV root 2>/dev/null || true
sudo tc qdisc replace dev $DEV root handle 1: htb default 20
sudo tc class replace dev $DEV parent 1: classid 1:1 htb rate $TOTAL ceil $TOTAL burst 64k cburst 64k
# Slice monitoring (SST 2, pool 10.45.1.0/24) : prioritaire
sudo tc class replace dev $DEV parent 1:1 classid 1:10 htb rate 10mbit ceil $TOTAL burst 64k cburst 64k prio 0
# Slice imagerie (SST 1, pool 10.45.2.0/24)
sudo tc class replace dev $DEV parent 1:1 classid 1:20 htb rate 40mbit ceil $TOTAL burst 64k cburst 64k prio 1
sudo tc filter replace dev $DEV protocol ip parent 1: prio 1 u32 match ip dst 10.45.1.0/24 flowid 1:10
sudo tc filter replace dev $DEV protocol ip parent 1: prio 2 u32 match ip dst 10.45.2.0/24 flowid 1:20
echo "=== Scénario D : HTB $TOTAL sur $DEV ==="
sudo tc qdisc show dev $DEV
sudo tc class show dev $DEV
sudo tc filter show dev $DEV parent 1:
