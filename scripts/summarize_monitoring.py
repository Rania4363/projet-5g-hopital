#!/usr/bin/env python3
import csv, glob, statistics, sys

pattern = sys.argv[1] if len(sys.argv) > 1 else "results/mon_ue*.csv"
allr, sent, lost = [], 0, 0
for f in sorted(glob.glob(pattern)):
    rows = list(csv.DictReader(open(f)))
    r = [float(x["rtt_ms"]) for x in rows if x["lost"] == "0"]
    l = sum(int(x["lost"]) for x in rows)
    sent += len(rows); lost += l
    allr += r
    moy = f"{statistics.mean(r):.2f}" if r else "-"
    print(f"{f}: moy={moy} ms  perdus={l}/{len(rows)}")

if allr:
    allr.sort()
    p95 = allr[int(0.95 * (len(allr) - 1))]
    print("-" * 50)
    print(f"GLOBAL  paquets={sent}  perte={100*lost/sent:.2f} %")
    print(f"RTT ms  min={allr[0]:.2f}  moy={statistics.mean(allr):.2f}  "
          f"p95={p95:.2f}  max={allr[-1]:.2f}")
