# Réseau 5G privé pour un hôpital connecté

Étude de la qualité de service (QoS) et de l'apport du Network Slicing, avec Open5GS et UERANSIM.

## Objectif

Un gros transfert d'imagerie médicale dégrade-t-il la surveillance des patients, et le Network Slicing limite-t-il cet effet ? Tous les flux sont simulés : aucune donnée réelle de patient.

## Architecture

- **VM1** (192.168.192.10) : cœur 5G Open5GS (AMF, SMF, UPF), WebUI (port 9999), serveurs hospitaliers simulés, InfluxDB et Grafana.
- **VM2** (192.168.192.20) : UERANSIM (gNB et UE simulés) et générateurs de trafic.
- Chemin des données : UE -> gNB -> cœur 5G -> serveurs.

Serveurs de test (sur l'interface ogstun, 10.45.0.1) :

| Port | Usage | Protocole |
|---|---|---|
| 5001 | Monitoring (écho, mesure du RTT) | UDP |
| 5002 | Imagerie (PACS simulé, mesure du débit) | TCP |
| 5003 | Vidéo (perte, débit, gigue) | UDP |

## Équipe et rôles

Chaque personne a une partie technique, rédige la section du rapport sur son bloc et présente ce bloc à la soutenance.

| Personne | Nom | Rôle | Parties techniques | Dossiers |
|---|---|---|---|---|
| P1 | | Slicing côté cœur Open5GS | Configurer les 2 tranches (smf, upf, amf, nssf : DNN, S-NSSAI, sous-réseaux) ; test d'isolation entre tranches (iptables) ; capture du trafic GTP-U (tcpdump) ; dépôt GitHub et README | configs/open5gs/ |
| P2 | | Trafic et scénarios | Adapter et automatiser les scripts ; lancer les scénarios A à E ; export vers InfluxDB ; diapositives | scripts/, scenarios/ |
| P3 | | QoS et monitoring | tc / HTB : congestion et priorité par tranche ; scénario E ; InfluxDB, Grafana et tableaux de bord | qos/, monitoring/ |
| P4 | | Accès, UE et analyse | Abonnés avec tranches (MongoDB) ; configuration des UE et du gNB par tranche ; 50 UE ; test d'authentification (mauvaise clé rejetée) ; graphiques, analyse, assemblage du rapport | configs/ueransim/, results/ |

Chaîne du projet : P1 sépare les flux, P4 y place les équipements, P3 les priorise, P2 mesure l'effet.

## Paramètres communs du slicing (P1 et P4)

| | Monitoring | Imagerie |
|---|---|---|
| SST | 2 | 1 |
| DNN | monitoring | imagerie |
| Sous-réseau | 10.45.1.0/24 | 10.45.2.0/24 |

La vidéo de téléconsultation est rattachée à la tranche imagerie (à confirmer).

## Structure du dépôt

- `configs/open5gs/` : configurations du cœur 5G
- `configs/ueransim/` : configurations du gNB et des UE
- `scripts/` : serveurs et clients de trafic, script de synthèse
- `scenarios/` : scripts des scénarios A à E
- `qos/` : scripts tc / HTB
- `monitoring/` : InfluxDB et Grafana
- `results/` : fichiers CSV de résultats et graphiques
- `docs/` : décisions communes (format des CSV, seuils de QoS)
- `rapport/` : sections du rapport et captures

## Démarrage de l'environnement (dans cet ordre)

1. VM1 : vérifier les services

        sudo systemctl is-active mongod open5gs-amfd open5gs-smfd open5gs-upfd open5gs-webui

2. VM1 : lancer les serveurs de test

        cd ~/projet5g
        nohup python3 server_monitoring.py > srv_monitoring.log 2>&1 &
        nohup python3 server_imagerie.py > srv_imagerie.log 2>&1 &
        nohup python3 server_video.py > srv_video.log 2>&1 &

3. VM2 : lancer le gNB (toujours avant les UE)

        cd ~/UERANSIM
        nohup ./build/nr-gnb -c config/mon-gnb.yaml > ~/gnb.log 2>&1 &
        grep "NG Setup" ~/gnb.log

4. VM2 : lancer les UE (ici 10)

        sudo nohup ./build/nr-ue -c config/mon-ue.yaml -n 10 > ~/ue.log 2>&1 &
        ip -4 -br a | grep uesimtun

## Scénarios expérimentaux

- **A** : monitoring seul (1, 10, 20, 50 moniteurs)
- **B** : imagerie seule, selon la bande passante
- **C** : cohabitation sans slicing (50 moniteurs et imagerie)
- **D** : cohabitation avec slicing (mêmes conditions que C)
- **E** : limites de l'isolation (charge d'imagerie croissante)

Chaque scénario est répété 5 fois. Les débits seront adaptés à la capacité réelle du réseau virtualisé (environ 70 à 80 Mbit/s mesurés sans limite).

## Résultats de référence (sans congestion)

| Mesure | Résultat |
|---|---|
| Monitoring, 1 UE | RTT moyen 2,63 ms, 0 % de perte |
| Monitoring, 10 UE | RTT moyen 5,12 ms, p95 7,8 ms, 0 % de perte |
| Imagerie, 20 Mo, 1 UE | environ 70 Mbit/s en montant, 80 en descendant |

## Limites

Pas de radio réelle, CPU partagé entre les VM, pas d'isolation des ressources radio (pas de RAN slicing).
