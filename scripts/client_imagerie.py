#!/usr/bin/env python3
import socket, struct, time, argparse, csv, os

p = argparse.ArgumentParser()
p.add_argument("--iface", default="uesimtun0")
p.add_argument("--server", default="10.45.0.1")
p.add_argument("--port", type=int, default=5002)
p.add_argument("--size-mb", type=float, default=20)
p.add_argument("--mode", choices=["U", "D"], default="U")  # U = montant, D = descendant
p.add_argument("--out", default="imagerie.csv")
a = p.parse_args()

size = int(a.size_mb * 1024 * 1024)
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, a.iface.encode())
s.connect((a.server, a.port))

t0 = time.perf_counter()
s.sendall(struct.pack("!cQ", a.mode.encode(), size))
if a.mode == "U":
    chunk = b"x" * 65536
    sent = 0
    while sent < size:
        n = min(len(chunk), size - sent)
        s.sendall(chunk[:n])
        sent += n
    s.recv(1)                       # attend l'accuse de reception
else:
    got = 0
    while got < size:
        d = s.recv(min(65536, size - got))
        if not d:
            break
        got += len(d)
dt = time.perf_counter() - t0
s.close()

mbps = size * 8 / dt / 1e6
print(f"Mode {a.mode}  Taille {a.size_mb} Mo  Duree {dt:.2f} s  Debit {mbps:.1f} Mbit/s")

new = not os.path.exists(a.out)
with open(a.out, "a", newline="") as f:
    w = csv.writer(f)
    if new:
        w.writerow(["timestamp", "mode", "size_mb", "duration_s", "throughput_mbps"])
    w.writerow([round(time.time(), 3), a.mode, a.size_mb, round(dt, 3), round(mbps, 2)])
