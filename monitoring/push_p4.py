import csv, os, urllib.request

URL = "http://localhost:8086/api/v2/write?org=hopital5g&bucket=projet5g_p4&precision=s"
BASE = 1797984000

def envoyer(fichier, scenario, tags):
    lignes = []
    with open(fichier) as f:
        for i, r in enumerate(csv.DictReader(f)):
            t = ",".join(f"{k}={r[k]}" for k in tags)
            champs = []
            for k, v in r.items():
                if k in tags:
                    continue
                try:
                    champs.append(f"{k}={float(v)}")
                except ValueError:
                    pass
            lignes.append(f"qos,scenario={scenario},{t} {','.join(champs)} {BASE+i}")
    req = urllib.request.Request(URL, data="\n".join(lignes).encode(),
        headers={"Authorization": "Token " + os.environ["INFLUX_TOKEN"]})
    urllib.request.urlopen(req)
    print(scenario, len(lignes), "lignes envoyees")

envoyer("summary_scenarioA.csv", "A", ["moniteurs", "repetition"])
envoyer("summary_scenarioB.csv", "B", ["limite_mbps"])
