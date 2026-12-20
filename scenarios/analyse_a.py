#!/usr/bin/env python3
"""Synthese du scenario A : un CSV resume + un tableau a l'ecran."""
import csv, glob, os, re, statistics, sys

SEUIL_LAT_MS = 50.0     # hypothese de depart du cahier des charges
SEUIL_PERTE_PCT = 0.1

base = sys.argv[1] if len(sys.argv) > 1 else "results/scenarioA"
rows_out = []

def cpu_idle(path):
    try:
        lines = open(path).read().splitlines()
        hdr = next(l.split() for l in lines if l.split() and l.split()[0] == "r")
        idx = hdr.index("id")
        vals = [int(l.split()[idx]) for l in lines
                if l.split() and l.split()[0].isdigit()]
        vals = vals[1:]  # la 1re ligne est la moyenne depuis le demarrage
        return round(statistics.mean(vals), 1) if vals else ""
    except Exception:
        return ""

def run_key(d):
    m = re.match(r"n(\d+)_run(\d+)$", os.path.basename(d))
    return (int(m.group(1)), int(m.group(2))) if m else (0, 0)

for d in sorted(glob.glob(os.path.join(base, "n*_run*")), key=run_key):
    n, r = run_key(d)
    files = sorted(glob.glob(os.path.join(d, "mon_ue*.csv")))
    if not files:
        continue
    all_rtt, sent, lost, jit, ok = [], 0, 0, [], 0
    for f in files:
        rows = list(csv.DictReader(open(f)))
        rtts = [float(x["rtt_ms"]) for x in rows if x["lost"] == "0"]
        l = sum(int(x["lost"]) for x in rows)
        sent += len(rows); lost += l; all_rtt += rtts
        # gigue = ecart moyen entre RTT consecutifs
        prev, diffs = None, []
        for x in rows:
            if x["lost"] == "0":
                v = float(x["rtt_ms"])
                if prev is not None:
                    diffs.append(abs(v - prev))
                prev = v
            else:
                prev = None
        if diffs:
            jit.append(statistics.mean(diffs))
        perte = 100 * l / len(rows) if rows else 100
        if rtts and perte <= SEUIL_PERTE_PCT and statistics.mean(rtts) < SEUIL_LAT_MS:
            ok += 1
    all_rtt.sort()
    p95 = all_rtt[int(0.95 * (len(all_rtt) - 1))] if all_rtt else ""
    rows_out.append({
        "moniteurs": n, "repetition": r, "paquets": sent, "perdus": lost,
        "perte_pct": round(100 * lost / sent, 3) if sent else "",
        "rtt_moy_ms": round(statistics.mean(all_rtt), 2) if all_rtt else "",
        "rtt_p95_ms": round(p95, 2) if p95 != "" else "",
        "rtt_max_ms": round(all_rtt[-1], 2) if all_rtt else "",
        "gigue_ms": round(statistics.mean(jit), 2) if jit else "",
        "moniteurs_conformes": f"{ok}/{len(files)}",
        "cpu_idle_pct": cpu_idle(os.path.join(d, "cpu.txt")),
    })

if not rows_out:
    sys.exit(f"Aucun resultat dans {base}")

out = os.path.join(base, "summary_scenarioA.csv")
with open(out, "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows_out[0].keys()))
    w.writeheader(); w.writerows(rows_out)

cols = list(rows_out[0].keys())
print("\n" + " | ".join(cols))
for x in rows_out:
    print(" | ".join(str(x[c]) for c in cols))
print(f"\nResume ecrit dans {out}")
