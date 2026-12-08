# P1 : Cœur de réseau 5G

## 1. Objectif
Déployer le cœur 5G avec Open5GS sur VM1, le connecter à la station de base simulée (VM2) et héberger les serveurs hospitaliers simulés.

## 2. Architecture et choix techniques
| Élément | Valeur |
|---|---|
| VM1 (cœur 5G) | 192.168.192.10 (interface ens33) |
| VM2 (gNB et UE) | 192.168.192.20 |
| Réseau des UE | interface ogstun, 10.45.0.1/16 |
| PLMN / TAC | 999/70, TAC 1 |
| Slice de référence | SST 1 |

L'AMF gère l'enregistrement et l'accès des équipements, le SMF les sessions PDU, l'UPF le trafic utilisateur et le NRF la découverte des fonctions réseau.

## 3. Mise en œuvre
- Adresse IP fixe configurée avec Netplan, cloud-init désactivé pour la persistance.
- AMF (NGAP) et UPF (GTP-U) configurés sur l'adresse de VM1.
- Routage IPv4 et NAT sauvegardés avec iptables-persistent, pare-feu ufw inactif.
- Interface web d'Open5GS (port 9999) utilisée pour l'abonné de test.
- Serveurs de test : supervision (UDP 5001), PACS simulé (TCP 5002), vidéo (UDP 5003).

Vérification : les trois serveurs écoutent sur 10.45.0.1 (UDP 5001, TCP 5002, UDP 5003), voir `preuves/serveurs.txt`.

## 4. Vérifications

### 4.1 Services
18 services Open5GS sont à l'état « running », dont l'AMF, le SMF, l'UPF, le NRF, le NSSF et la WebUI. La liste comprend aussi des composants 4G (MME, HSS, SGW, PCRF), non étudiés dans ce projet. Voir `preuves/services.txt`.

### 4.2 Interfaces
| Interface | Protocole | Point d'écoute observé |
|---|---|---|
| N2 (gNB - AMF) | NGAP sur SCTP | 192.168.192.10:38412 (AMF) |
| N3 (gNB - UPF) | GTP-U sur UDP | 192.168.192.10:2152 (UPF) |
| N4 (SMF - UPF) | PFCP sur UDP | 127.0.0.4:8805 (SMF), 127.0.0.7:8805 (UPF) |

Voir `preuves/ports.txt` et `preuves/sctp.txt`.

### 4.3 Connexion du gNB
Journal de l'AMF (05/12) :
- 18:55:43.517 : nombre de gNB à 0, au redémarrage de l'AMF.
- 18:55:57.200 : gNB 192.168.192.20 accepté sur N2.
- 18:55:57.237 : nombre de gNB à 1.

Côté gNB : « NG Setup procedure is successful ». Voir `preuves/n2_log.txt`.

### 4.4 Connectivité de bout en bout
Ping depuis l'UE (10.45.0.3) vers 10.45.0.1 : 4 paquets envoyés, 4 reçus, 0 % de perte, RTT min/moy/max = 4,07 / 9,08 / 22,53 ms.

### 4.5 Captures réseau
L'analyse détaillée des échanges NGAP, PFCP et GTP-U avec tcpdump et Wireshark est présentée dans la section P4 (observabilité).

## 5. Problèmes rencontrés et solutions
- Résolution DNS perdue pendant la configuration réseau : diagnostiquée puis rétablie.
- Clé s_nssai dupliquée dans amf.yaml sur VM1 : version du dépôt restaurée, puis NG Setup et connectivité d'un UE vérifiés.

## 6. Limites
- Environnement virtualisé, sans radio réelle.
- Fonctions du cœur regroupées sur une seule machine virtuelle.
