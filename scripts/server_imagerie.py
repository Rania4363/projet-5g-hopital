#!/usr/bin/env python3
import socket, struct, threading, argparse

p = argparse.ArgumentParser()
p.add_argument("--bind", default="10.45.0.1")
p.add_argument("--port", type=int, default=5002)
a = p.parse_args()

def recvn(c, n):
    buf = b""
    while len(buf) < n:
        d = c.recv(n - len(buf))
        if not d:
            raise ConnectionError("connexion fermee")
        buf += d
    return buf

def handle(c):
    try:
        mode, size = struct.unpack("!cQ", recvn(c, 9))
        if mode == b"U":            # le client envoie, le serveur recoit
            got = 0
            while got < size:
                d = c.recv(min(65536, size - got))
                if not d:
                    break
                got += len(d)
            c.sendall(b"K")         # accuse de reception
        else:                       # le serveur envoie, le client recoit
            chunk = b"x" * 65536
            sent = 0
            while sent < size:
                n = min(len(chunk), size - sent)
                c.sendall(chunk[:n])
                sent += n
    except Exception as e:
        print("erreur:", e, flush=True)
    finally:
        c.close()

s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind((a.bind, a.port))
s.listen(64)
print(f"Serveur imagerie TCP en ecoute sur {a.bind}:{a.port}", flush=True)
while True:
    c, _ = s.accept()
    threading.Thread(target=handle, args=(c,), daemon=True).start()
