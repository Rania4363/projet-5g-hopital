#!/usr/bin/env python3
import socket, argparse

p = argparse.ArgumentParser()
p.add_argument("--bind", default="10.45.0.1")
p.add_argument("--port", type=int, default=5001)
a = p.parse_args()

s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind((a.bind, a.port))
print(f"Serveur echo UDP en ecoute sur {a.bind}:{a.port}", flush=True)
while True:
    data, addr = s.recvfrom(2048)
    s.sendto(data, addr)
