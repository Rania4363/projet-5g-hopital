#!/usr/bin/env python3
"""Crée les 4 fichiers UE à partir de votre fichier UE réel (avec les clés).
Usage : python3 1_fichiers_ue.py /chemin/votre-ue.yaml   -> dossier ~/ue-configs (hors GitHub)"""
import os, re, sys
src = open(sys.argv[1]).read().replace("\r", "")
out = os.path.expanduser("~/ue-configs"); os.makedirs(out, exist_ok=True)

def bloc(texte, nom, contenu):
    motif = rf"^{nom}:[^\n]*\n(?:[ \t]+[^\n]*\n|[ \t]*\n|#[^\n]*\n)*?(?=^\S|\Z)"
    nouveau, n = re.subn(motif, f"{nom}:\n{contenu}\n", texte, flags=re.M)
    if n != 1: sys.exit(f"Bloc {nom} introuvable")
    return nouveau

for fichier, imsi, dnn, sst in [("mon", 1, "monitoring", 2), ("img", 51, "imagerie", 1),
                                ("mon-internet", 1, "internet", 1), ("img-internet", 51, "internet", 1)]:
    t = re.sub(r"^supi:.*$", f"supi: 'imsi-99970{imsi:010d}'", src, flags=re.M)
    t = bloc(t, "sessions", f"  - type: 'IPv4'\n    apn: '{dnn}'\n    slice:\n      sst: {sst}")
    for nom in ("configured-nssai", "default-nssai"):
        t = bloc(t, nom, f"  - sst: {sst}")
    open(f"{out}/{fichier}.yaml", "w").write(t)
    print("créé :", f"{out}/{fichier}.yaml")
