
#!/usr/bin/env bash
set -Eeuo pipefail

REPO="$HOME/projet-5g-p3"
OUT="$REPO/results/scenario_C_complet"
N=50
REPS=5
IMAGE_SIZE_MB=300
SERVER="10.45.0.1"

# Débit commun limité pour chaque série de mesures.
RATES=("20mbit" "50mbit" "100mbit")
LABELS=("20M" "50M" "100M")

ns() {
    printf "ueransim-99970%010d-%s-psi1" "$1" "$2"
}

cd "$REPO"
mkdir -p "$OUT"

echo "=== SCÉNARIO C : COHABITATION SANS SLICING ==="
echo "Moniteurs : $N"
echo "Transfert d'imagerie TCP : ${IMAGE_SIZE_MB} Mo"
echo "Répétitions par débit : $REPS"
echo

# Vérifier les 50 UE de monitoring et l'UE d'imagerie.
for i in $(seq 1 "$N"); do
    X="$(ns "$i" internet)"
    if ! ip netns list | awk '{print $1}' | grep -Fxq "$X"; then
        echo "ERREUR : UE de monitoring absent : $X"
        echo "Démarre d'abord le gNB et les 50 UE du scénario C."
        exit 1
    fi
done

NS_IMG="$(ns 51 internet)"
if ! ip netns list | awk '{print $1}' | grep -Fxq "$NS_IMG"; then
    echo "ERREUR : UE d'imagerie absent : $NS_IMG"
    exit 1
fi

# Vérifier le serveur d'imagerie TCP.
if ! sudo ss -lnt | grep -q ':5002'; then
    echo "ERREUR : serveur TCP d'imagerie absent sur le port 5002."
    echo "Démarre scripts/server_imagerie.py avant de continuer."
    exit 1
fi

# Vérifier le client d'imagerie et le client de monitoring.
python3 "$REPO/scripts/client_imagerie.py" --help >/dev/null 2>&1 || true
test -f "$REPO/scripts/client_monitoring.py" || {
    echo "ERREUR : client_monitoring.py introuvable."
    exit 1
}

# Vérifier la connectivité des UE.
for i in 1 2 3 51; do
    if [ "$i" -eq 51 ]; then
        X="$NS_IMG"
    else
        X="$(ns "$i" internet)"
    fi
    if ! sudo ip netns exec "$X" ping -c 1 -W 2 "$SERVER" >/dev/null; then
        echo "ERREUR : le namespace $X ne joint pas $SERVER."
        exit 1
    fi
done

# Préserver les résultats existants : cette série utilise un dossier dédié.
echo "Résultats : $OUT"
echo "Vérifications initiales terminées."
echo
echo "ATTENTION : le lancement des mesures est suspendu."
echo "Il faut confirmer les arguments exacts de client_imagerie.py"
echo "et la configuration actuelle du goulot avant d'exécuter les essais."

