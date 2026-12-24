#!/usr/bin/env python3
import socket, struct, time, argparse, csv, statistics

p = argparse.ArgumentParser()
p.add_argument("--iface", default="uesimtun0")
p.add_argument("--server", default="10.45.0.1")
p.add_argument("--port", type=int, default=5001)
p.add_argument("--interval", type=float, default=1.0)
p.add_argument("--count", type=int, default=30)
p.add_argument("--size", type=int, default=200)
p.add_argument("--timeout", type=float, default=1.0)
p.add_argument("--out", default="monitor.csv")
a = p.parse_args()

s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
# Force le trafic a passer par l'interface 5G (necessite root)
s.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, a.iface.encode())
s.settimeout(a.timeout)

rows, rtts = [], []
for seq in range(a.count):
    t0 = time.perf_counter()
    payload = struct.pack("!I", seq).ljust(a.size, b"\0")
    s.sendto(payload, (a.server, a.port))
    rtt = None
    deadline = t0 + a.timeout
    while (left := deadline - time.perf_counter()) > 0:
        s.settimeout(left)
        try:
            data, _ = s.recvfrom(2048)
        except socket.timeout:
            break
        if struct.unpack("!I", data[:4])[0] == seq:
            rtt = (time.perf_counter() - t0) * 1000
            break
    rows.append((seq, time.time(), "" if rtt is None else round(rtt, 3), 0 if rtt is not None else 1))
    if rtt is not None:
        rtts.append(rtt)
    time.sleep(max(0, a.interval - (time.perf_counter() - t0)))

with open(a.out, "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["seq", "timestamp", "rtt_ms", "lost"])
    w.writerows(rows)

lost = a.count - len(rtts)
print(f"Envoyes: {a.count}  Perdus: {lost} ({100*lost/a.count:.1f} %)")
if rtts:
    print(f"RTT ms  min={min(rtts):.2f}  moy={statistics.mean(rtts):.2f}  max={max(rtts):.2f}")
print(f"Resultats ecrits dans {a.out}")
