#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0"
  exit 1
fi

MACHINE="${1:-vm2}"

cscli machines validate "$MACHINE"

cscli bouncers delete vm2-fw-bouncer >/dev/null 2>&1 || true
KEY="$(cscli bouncers add vm2-fw-bouncer -o raw)"

echo "Machine $MACHINE validated."
echo "Put this line into lab/lab.env on VM2, then run lab/vm2/install.sh again:"
echo "BOUNCER_KEY=$KEY"
