# Reproduction P2 : accès 5G avec UERANSIM

## 1. Architecture

Le laboratoire utilise une seule VM Ubuntu Server 24.04.

- Open5GS : cœur 5G déjà installé et configuré dans P1.
- UERANSIM : simulation du gNB et des UE.
- UERANSIM 3.4.0.
- Open5GS 2.8.0.

Cette documentation ne demande pas de réinstaller Open5GS.

## 2. Paramètres du laboratoire

- MCC : 999
- MNC : 70
- TAC : 1
- AMF : 127.0.0.5
- Port NGAP : 38412
- UPF : 10.45.0.1
- APN : internet
- Slice : SST 1
- Nombre d'UE : 20

## 3. Installation UERANSIM

Pour une nouvelle VM uniquement :

    sudo apt update
    sudo apt install -y git make gcc g++ libsctp-dev lksctp-tools iproute2
    sudo snap install cmake --classic

    git clone https://github.com/aligungr/UERANSIM.git
    cd UERANSIM
    make

Si UERANSIM est déjà installé, ne pas refaire cette étape.

## 4. Configurations locales

Les modèles sont disponibles dans :

- configs/ueransim/mon-gnb.yaml
- configs/ueransim/mon-ue.yaml

Créer les configurations locales :

    mkdir -p ~/projets-5g/configs-local

    cp configs/ueransim/mon-gnb.yaml ~/projets-5g/configs-local/gnb-local.yaml

    cp configs/ueransim/mon-ue.yaml ~/projets-5g/configs-local/ue-local.yaml

Adapter les paramètres au cœur Open5GS local.

Le fichier ue-local.yaml doit contenir les clés K et OPC correspondant aux abonnés.

Ne jamais publier ces clés dans GitHub.

## 5. Abonnés

Les 20 abonnés du laboratoire actuel sont déjà créés dans Open5GS.

Pour un nouvel environnement, utiliser le script :

    ./scripts/create_subscribers.sh 20

Ne pas relancer cette opération dans le laboratoire déjà configuré.

## 6. Démarrage du gNB

    ./scripts/start_gnb.sh

Le script utilise la configuration locale gnb-local.yaml.

## 7. Démarrage des UE

Dans un autre terminal :

    ./scripts/start_ues.sh 20

Le script utilise la configuration locale ue-local.yaml.

## 8. Vérification

    sudo ~/UERANSIM/build/nr-cli --dump

    sudo ip netns list

Chaque UE doit disposer d'une interface uesimtun0 et d'une adresse IPv4.

## 9. Test de connectivité

    ./scripts/test_ue_connectivity.sh

La destination testée est l'UPF 10.45.0.1.

Le résultat est enregistré dans :

    results/connectivite_20_ue.csv

## 10. Arrêt

    ./scripts/stop_5g.sh

## 11. Résultats obtenus le 16 décembre 2026

- UE testés : 20
- Tests réussis : 20
- Échecs : 0
- Taux de réussite : 100 %

Il s'agit d'une simulation 5G avec UERANSIM dans un environnement virtualisé, et non d'une mesure radio d'un réseau 5G réel.

## 12. Création de l'environnement avec Vagrant

### Objectif

Vagrant permet d'automatiser la création de la machine virtuelle utilisée
par le projet. Il facilite la mise en place d'un environnement de base
similaire pour tous les membres de l'équipe.

Le fichier `Vagrantfile`, situé à la racine du dépôt, définit les paramètres
de la machine virtuelle.

### Configuration matérielle

- Système : Ubuntu Server 24.04
- Box : bento/ubuntu-24.04
- Nom de la VM : ubuntu-server
- Disque principal : 50 Go
- Mémoire RAM : 6 Go
- Processeurs : 2 vCPU
- Hyperviseur : VMware Workstation

### Prérequis

Chaque membre doit installer :
- VMware Workstation
- Vagrant
- Le fournisseur VMware de Vagrant et ses composants requis

### Création et démarrage

Depuis le dossier du projet sur Windows, contenant le Vagrantfile :

    vagrant up

Pour accéder à Ubuntu :

    vagrant ssh

Pour arrêter la machine virtuelle :

    vagrant halt

### Rôle et limites de Vagrant

Vagrant automatise la création de la machine virtuelle et définit ses
ressources matérielles.

Le Vagrantfile ne réalise pas l'installation d'Open5GS ni d'UERANSIM.
Ces composants doivent être installés et configurés séparément en suivant
les instructions de reproduction du projet.

Les configurations locales contenant les paramètres sensibles restent
sur chaque machine et ne doivent pas être publiées sur GitHub.
