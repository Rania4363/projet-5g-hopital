# Validation P2, 16 décembre 2026

## Environnement
- Open5GS : 2.8.0
- UERANSIM : 3.4.0
- UE et cœur 5G sur la même VM Ubuntu Server
- gNB connecté à l'AMF

## Tests réalisés

### Un UE
- IMSI : 999700000000001
- Enregistrement : réussi
- Session PDU : réussie
- Adresse UE : 10.45.0.4
- Ping vers 10.45.0.1 : 4/4, 0 % de perte
- TCP montant : 363 Mbit/s
- TCP descendant : 390 Mbit/s

### Deux UE
- IMSI 1 : 999700000000001
- IMSI 2 : 999700000000002
- Deux UE visibles dans nr-cli
- Deux namespaces réseau détectés

Note : la validation individuelle des deux sessions PDU simultanées reste à documenter.

## Limites
Les débits sont mesurés dans un environnement virtualisé avec UERANSIM.
Ils ne représentent pas un débit radio 5G réel.
