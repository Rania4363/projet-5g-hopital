#!/bin/bash
# Usage : ./create_subscribers.sh [NB]   (à lancer sur VM1)
N=${1:-50}
BASE=999700000000000
K=465B5CE8B199B49FAA5F0A2EE238A6BC
OPC=E8ED289DEBA952E4283B54E88E6183CA
for i in $(seq 1 $N); do
  open5gs-dbctl add $((BASE + i)) $K $OPC
done
open5gs-dbctl showall | grep -c imsi
