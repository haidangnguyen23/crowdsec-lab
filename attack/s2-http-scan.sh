#!/usr/bin/env bash
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

TARGET="${1:-${VM1_IP:-}}"
if [[ -z "$TARGET" ]]; then
  echo "Usage: $0 <target-ip>"
  exit 1
fi

require_tool nikto
require_tool nmap
require_tool bc

port_open "$TARGET" 80 || { echo "HTTP port is not reachable before the attack"; exit 1; }

START=$(date +%s.%N)
nmap -sV -p 22,80,8081 --host-timeout 60s --script http-enum "$TARGET" >/tmp/nmap.log 2>&1
nikto -h "http://$TARGET/" -maxtime 90s >/tmp/nikto.log 2>&1 &
NIKTO_PID=$!

wait_until_blocked "$TARGET" 80 "$START" 120
RESULT=$?

kill "$NIKTO_PID" >/dev/null 2>&1 || true
exit "$RESULT"
