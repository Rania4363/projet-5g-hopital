#!/usr/bin/env python3
"""Synthese du scenario B : un CSV resume + un tableau a l'ecran."""
import csv, glob, os, re, statistics, sys

SEUIL_S = 30.0   # hypothese du cahier des charges : 100 Mo en moins de 30 s

base = sys.argv[1] if len(sys.argv) > 1 else "results/scenarioB"
runs = {}
for f in glob.glob(os.path.join(base, "r*_run*.csv")):
    m = re.match(r"r(\d+)_run(\d+)\.csv$", os.path.basename(f))
    if not m:
        continue
    rate = int(m.group(1))
    for row in csv.DictReader(open(f)):
        runs.setdefault(rate, []).append(
            (float(row["duration_s"]), float(row["throughput_mbps"]), float(row["size_mb"])))

if not runs:
    sys.exit(f"Aucun resultat dans {base}")

out_rows = []
for rate in sorted(runs):
    d = [x[0] for x in runs[rate]]
    t = [x[1] for x in runs[rate]]
    ok = sum(1 for x in d if x < SEUIL_S)
    out_rows.append({
        "limite_mbps": rate,
        "taille_mo": runs[rate][0][2],
        "essais": len(d),
        "duree_moy_s": round(statistics.mean(d), 2),
        "duree_min_s": round(min(d), 2),
        "duree_max_s": round(max(d), 2),
        "debit_moy_mbps": round(statistics.mean(t), 2),
        "debit_ecart_type": round(statistics.pstdev(t), 2),
        "debit_sur_limite_pct": round(100 * statistics.mean(t) / rate, 1),
        "essais_sous_30s": f"{ok}/{len(d)}",
    })

out = os.path.join(base, "summary_scenarioB.csv")
with open(out, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(out_rows[0].keys()))
    w.writeheader(); w.writerows(out_rows)

cols = list(out_rows[0].keys())
print("\n" + " | ".join(cols))
for x in out_rows:
    print(" | ".join(str(x[c]) for c in cols))
print(f"\nResume ecrit dans {out}")
