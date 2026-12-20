#!/usr/bin/env bash
set -euo pipefail
sudo tc qdisc replace dev ogstun root fq_codel
sudo tc qdisc show dev ogstun
