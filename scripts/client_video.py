#!/usr/bin/env python3
import socket, struct, time, argparse

p = argparse.ArgumentParser()
p.add_argument("--iface", default="uesimtun0")
p.add_argument("--server", default="10.45.0.1")
p.add_argument("--port", type=int, default=5003)
p.add_argument("--rate-mbps", type=float, default=4.0)
p.add_argument("--size", type=int, default=1200)
p.add_argument("--duration", type=float, default=20)
a = p.parse_args()

END = 0xFFFFFFFF
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, a.iface.encode())

interval = a.size * 8 / (a.rate_mbps * 1e6)
n_total = int(a.duration / interval)
start = time.perf_counter()
for seq in range(n_total):
    target = start + seq * interval
    while time.perf_counter() < target:
        pass
    s.sendto(struct.pack("!Id", seq, time.time()).ljust(a.size, b"\0"), (a.server, a.port))
for _ in range(5):                      # marqueur de fin, envoye plusieurs fois
    s.sendto(struct.pack("!Id", END, time.time()), (a.server, a.port))
    time.sleep(0.05)
el = time.perf_counter() - start
print(f"Envoyes: {n_total} paquets en {el:.1f} s (debit cible {a.rate_mbps} Mbit/s)")
