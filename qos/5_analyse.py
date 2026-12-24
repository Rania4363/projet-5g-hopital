#!/usr/bin/env python3
"""Usage : python3 5_analyse.py ~/projet-5g-p3/results/final"""
import csv, glob, json, os, re, statistics as st, sys
base = sys.argv[1]; lignes = []
def tc(d):
    """Octets et paquets rejetés de la classe 1:20 (imagerie) entre tc_avant et tc_apres."""
    def lire(n):
        t = open(f"{d}/{n}").read()
        m = re.search(r"class htb 1:20 .*?\n Sent (\d+) bytes \d+ pkt \(dropped (\d+)", t, re.S)
        return int(m.group(1)), int(m.group(2))
    try:
        (b0, d0), (b1, d1) = lire("tc_avant.txt"), lire("tc_apres.txt")
        return round((b1 - b0) * 8 / 75 / 1e6, 1), d1 - d0
    except Exception: return "", ""
for d in sorted(glob.glob(f"{base}/*_r*")):
    rtt, gig, envoyes, bons, nmon = [], [], 0, 0, 0
    for f in glob.glob(f"{d}/mon_ue*.csv"):
        rows = list(csv.DictReader(open(f))); envoyes += len(rows)
        v = [float(x["rtt_ms"]) for x in rows if x["lost"] == "0"]
        nmon += 1
        if v and st.mean(v) < 50 and 100 * (len(rows) - len(v)) / len(rows) <= 0.1: bons += 1
        rtt += v; gig += [abs(b - a) for a, b in zip(v, v[1:])]
    if not rtt: print("aucune réponse :", d); continue
    rtt.sort()
    nom = os.path.basename(d); offert = float(nom.split("_")[1].rstrip("M"))
    try:
        perte_img = round(json.load(open(f"{d}/imagerie.json"))["end"]["sum"]["lost_percent"], 2)
        debit = round(offert * (1 - perte_img / 100), 1)
    except Exception: perte_img = debit = ""
    tcm, tcd = tc(d)
    perte = 100 * (envoyes - len(rtt)) / envoyes
    lignes.append([os.path.basename(d), envoyes, round(perte, 3),
                   round(st.mean(rtt), 2), round(rtt[int(.95 * (len(rtt) - 1))], 2),
                   round(rtt[-1], 2), round(st.mean(gig), 2) if gig else "", offert, debit, perte_img, f"{bons}/{nmon}", tcm, tcd, "OUI" if st.mean(rtt) < 50 and perte <= 0.1 else "NON"])
entete = "essai envoyes perte_pct rtt_moy_ms rtt_p95_ms rtt_max_ms gigue_ms imagerie_offerte_mbps imagerie_recue_mbps imagerie_perte_pct moniteurs_ok imagerie_tc_mbps imagerie_drops_tc seuils_ok".split()
w = csv.writer(open(f"{base}/resume.csv", "w", newline="")); w.writerow(entete); w.writerows(lignes)
for l in [entete] + lignes: print(" | ".join(map(str, l)))
