#!/usr/bin/env python3
import socket, struct, time, argparse, csv, os

p = argparse.ArgumentParser()
p.add_argument("--bind", default="10.45.0.1")
p.add_argument("--port", type=int, default=5003)
p.add_argument("--out", default="video_server.csv")
a = p.parse_args()

END = 0xFFFFFFFF
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind((a.bind, a.port))
print(f"Serveur video UDP en ecoute sur {a.bind}:{a.port}", flush=True)

streams = {}   # une entree par UE (adresse IP source)

def report(ip, st):
    dur = st["last_r"] - st["first_r"]
    sent = st["max_seq"] + 1
    lost = sent - st["recv"]
    mbps = st["bytes"] * 8 / dur / 1e6 if dur > 0 else 0
    jit_ms = st["jit"] * 1000
    print(f"[{ip}] recus={st['recv']}/{sent} perte={100*lost/sent:.2f} % "
          f"debit={mbps:.2f} Mbit/s gigue={jit_ms:.3f} ms", flush=True)
    new = not os.path.exists(a.out)
    with open(a.out, "a", newline="") as f:
        w = csv.writer(f)
        if new:
            w.writerow(["timestamp", "ue_ip", "sent", "received", "loss_pct", "throughput_mbps", "jitter_ms"])
        w.writerow([round(time.time(), 3), ip, sent, st["recv"],
                    round(100 * lost / sent, 3), round(mbps, 3), round(jit_ms, 3)])

while True:
    data, addr = s.recvfrom(2048)
    r = time.time()
    seq, ts = struct.unpack("!Id", data[:12])
    ip = addr[0]
    if seq == END:
        if ip in streams:
            report(ip, streams.pop(ip))
        continue
    st = streams.get(ip)
    if st is None:
        st = streams[ip] = dict(recv=0, bytes=0, max_seq=-1, first_r=r,
                                last_r=r, prev=None, jit=0.0)
    st["recv"] += 1
    st["bytes"] += len(data)
    st["last_r"] = r
    st["max_seq"] = max(st["max_seq"], seq)
    if st["prev"] is not None:
        pr, pts = st["prev"]
        d = abs((r - pr) - (ts - pts))
        st["jit"] += (d - st["jit"]) / 16
    st["prev"] = (r, ts)
