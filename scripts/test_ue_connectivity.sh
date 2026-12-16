#!/usr/bin/env bash
set -u

TARGET="${1:-10.45.0.1}"
OUTPUT="results/connectivite_20_ue.csv"

mkdir -p results
echo "date,imsi,adresse_ip,destination,resultat" > "$OUTPUT"

SUCCESS=0
FAILED=0

for NS in $(sudo ip netns list | awk '{print $1}' | grep '^ueransim-' | sort); do
    IMSI=$(echo "$NS" | sed -E 's/^ueransim-(.*)-internet-psi1$/\1/')

    IP=$(sudo ip netns exec "$NS" \
        ip -o -4 addr show dev uesimtun0 2>/dev/null |
        awk '{split($4,a,"/"); print a[1]}')

    if [[ -n "$IP" ]] && sudo ip netns exec "$NS" ping -c 1 -W 2 "$TARGET" >/dev/null 2>&1; then
        echo "OK : $IMSI ($IP)"
        echo "$(date -Is),$IMSI,$IP,$TARGET,OK" >> "$OUTPUT"
        ((SUCCESS+=1))
    else
        echo "ECHEC : $IMSI"
        echo "$(date -Is),$IMSI,$IP,$TARGET,ECHEC" >> "$OUTPUT"
        ((FAILED+=1))
    fi
done

echo "Réussis : $SUCCESS"
echo "Échecs : $FAILED"
echo "CSV : $OUTPUT"
