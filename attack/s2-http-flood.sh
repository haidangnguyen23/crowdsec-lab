#!/usr/bin/env bash
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

TARGET="${1:-${VM1_IP:-}}"
PORT="${2:-80}"
DURATION="${3:-20}"
if [[ -z "$TARGET" ]]; then
  echo "Usage: $0 <target-ip> [port] [duration-seconds]"
  exit 1
fi

require_tool bc

port_open "$TARGET" "$PORT" || { echo "Port $PORT is not reachable before the attack"; exit 1; }

START=$(date +%s.%N)

if command -v wrk >/dev/null 2>&1; then
  wrk -t2 -c20 -d"${DURATION}s" "http://$TARGET:$PORT/" >/tmp/flood.log 2>&1 &
else
  require_tool ab
  ab -n 100000 -c 20 -t "$DURATION" "http://$TARGET:$PORT/" >/tmp/flood.log 2>&1 &
fi
LOAD_PID=$!

wait_until_blocked "$TARGET" "$PORT" "$START" "$DURATION"
RESULT=$?

kill "$LOAD_PID" >/dev/null 2>&1 || true
tail -n 15 /tmp/flood.log
exit "$RESULT"
