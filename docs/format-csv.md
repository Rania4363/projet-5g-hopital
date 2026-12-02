# Format des fichiers de résultats

Tous les fichiers sont des CSV avec une ligne d'en-tête. Ne pas renommer les colonnes sans prévenir l'équipe.

## Monitoring (client_monitoring.py)

Un fichier par UE et par exécution.

| Colonne | Contenu |
|---|---|
| seq | Numéro du paquet |
| timestamp | Heure d'envoi (secondes depuis 1970) |
| rtt_ms | Aller-retour en millisecondes (vide si paquet perdu) |
| lost | 0 si reçu, 1 si perdu |

## Imagerie (client_imagerie.py)

Une ligne par transfert, ajoutée au fichier.

| Colonne | Contenu |
|---|---|
| timestamp | Heure de la mesure |
| mode | U (montant) ou D (descendant) |
| size_mb | Taille transférée en Mo |
| duration_s | Durée en secondes |
| throughput_mbps | Débit en Mbit/s |

## Vidéo (server_video.py, fichier créé sur VM1)

Une ligne par flux terminé.

| Colonne | Contenu |
|---|---|
| timestamp | Heure de fin du flux |
| ue_ip | Adresse IP de l'UE émetteur |
| sent | Paquets envoyés |
| received | Paquets reçus |
| loss_pct | Perte en pourcentage |
| throughput_mbps | Débit reçu en Mbit/s |
| jitter_ms | Gigue en millisecondes (calcul RFC 3550) |

## Convention de nommage

Chaque exécution est rangée dans un dossier par scénario :

    results/scenario_A/mon_n10_run1_ue0.csv
    results/scenario_C/imagerie_50mbps_run3.csv

Le nom indique le flux (mon, imagerie, video), le paramètre principal (n10, 50mbps) et le numéro de répétition (run1 à run5).

## Unités

Latence et gigue en millisecondes, débits en Mbit/s, tailles en Mo, durées en secondes.
