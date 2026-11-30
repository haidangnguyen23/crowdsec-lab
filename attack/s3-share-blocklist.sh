#!/usr/bin/env bash
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

VICTIM_B="${1:-${VM2_IP:-}}"
VICTIM_A="${2:-${VM1_IP:-}}"
if [[ -z "$VICTIM_B" || -z "$VICTIM_A" ]]; then
  echo "Usage: $0 <vm2-ip> <vm1-ip>"
  exit 1
fi

require_tool hydra
require_tool bc

port_open "$VICTIM_A" 22 || { echo "VM1 SSH is not reachable before the attack"; exit 1; }
port_open "$VICTIM_B" 22 || { echo "VM2 SSH is not reachable before the attack"; exit 1; }

echo "Attacking only VM2 ($VICTIM_B). VM1 ($VICTIM_A) is never touched."
START=$(date +%s.%N)
hydra -L "$ATTACK_DIR/wordlists/users.txt" -P "$ATTACK_DIR/wordlists/passwords.txt" -t 4 -f "ssh://$VICTIM_B" >/tmp/hydra-vm2.log 2>&1 &
HYDRA_PID=$!

wait_until_blocked "$VICTIM_B" 22 "$START" 120
kill "$HYDRA_PID" >/dev/null 2>&1 || true

sleep 12

for i in 1 2 3; do
  if port_open "$VICTIM_A" 22; then
    echo "VM1 SSH still reachable (attempt $i)"
    sleep 5
  else
    echo "VM1 SSH is now blocked for this attacker without any attack against VM1: blocklist shared via LAPI"
    exit 0
  fi
done

echo "VM1 still reachable. Check lab/vm2 bouncer and cscli decisions list on VM1."
exit 1
