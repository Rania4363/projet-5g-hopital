#!/usr/bin/env bash
# Scénario C : goulot commun sur ogstun, une seule file pour tous les flux (sans slicing)
set -euo pipefail
DEV=ogstun
RATE=${1:-50mbit}
sudo tc qdisc replace dev $DEV root tbf rate $RATE burst 64kb latency 50ms
echo "=== Scénario C : goulot $RATE sur $DEV ==="
sudo tc -s qdisc show dev $DEV
