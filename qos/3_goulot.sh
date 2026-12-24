#!/bin/bash
# Usage : ./3_goulot.sh C   (une seule classe)   ou   ./3_goulot.sh D   (deux classes, aussi pour E)
set -e
M=${1:?C ou D}; DEV=ogstun; B="burst 64k cburst 64k"
sudo tc qdisc del dev $DEV root 2>/dev/null || true
if [ "$M" = C ]; then
  sudo tc qdisc add dev $DEV root handle 1: htb default 20
  sudo tc class add dev $DEV parent 1: classid 1:20 htb rate 50mbit ceil 50mbit $B
else
  sudo tc qdisc add dev $DEV root handle 1: htb default 20
  sudo tc class add dev $DEV parent 1: classid 1:1 htb rate 50mbit ceil 50mbit $B
  sudo tc class add dev $DEV parent 1:1 classid 1:10 htb rate 10mbit ceil 50mbit $B prio 0
  sudo tc class add dev $DEV parent 1:1 classid 1:20 htb rate 40mbit ceil 50mbit $B prio 1
  sudo tc filter add dev $DEV protocol ip parent 1: prio 1 u32 match ip dst 10.45.1.0/24 flowid 1:10
fi
for c in $([ "$M" = C ] && echo 20 || echo 10 20); do sudo tc qdisc add dev $DEV parent 1:$c handle $c: pfifo limit 1000; done
sudo tc class show dev $DEV
