#!/bin/bash
# Namespace "srv" (source du trafic d'imagerie) + serveur iperf3. Sans danger si relancé.
if ! ip netns list | grep -qw srv; then
  sudo ip netns add srv
  sudo ip link add veth-h type veth peer name veth-s
  sudo ip link set veth-s netns srv
  sudo ip addr add 10.200.0.1/24 dev veth-h
  sudo ip link set veth-h up
  sudo ip netns exec srv ip addr add 10.200.0.2/24 dev veth-s
  sudo ip netns exec srv ip link set veth-s up
  sudo ip netns exec srv ip link set lo up
  sudo ip netns exec srv ip route add default via 10.200.0.1
fi
sudo sysctl -qw net.ipv4.ip_forward=1
if ! sudo ip netns exec srv ss -ltn | grep -q ':5201 '; then
  sudo ip netns exec srv iperf3 -s -D
  sleep 1
fi
sudo ip netns exec srv ss -ltn | grep -q ':5201 ' || { echo "serveur iperf3 non démarré"; exit 1; }
