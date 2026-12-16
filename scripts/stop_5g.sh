#!/usr/bin/env bash

echo "Arrêt des UE..."
sudo pkill -x nr-ue || true

echo "Arrêt du gNB..."
sudo pkill -x nr-gnb || true

echo "Processus UERANSIM arrêtés."
