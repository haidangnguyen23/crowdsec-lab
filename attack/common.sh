#!/usr/bin/env bash

ATTACK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${LAB_ENV:-$ATTACK_DIR/../lab/lab.env}"

if [[ -f "$ENV_FILE" ]]; then
  source "$ENV_FILE"
fi

require_tool() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing tool: $1"
    exit 1
  fi
}

port_open() {
  timeout 1 bash -c "</dev/tcp/$1/$2" >/dev/null 2>&1
}

wait_until_blocked() {
  local host="$1" port="$2" start="$3" limit="${4:-120}"
  while port_open "$host" "$port"; do
    now=$(date +%s.%N)
    if (( $(echo "$now - $start > $limit" | bc -l) )); then
      echo "Not blocked within ${limit}s"
      return 1
    fi
    sleep 0.5
  done
  now=$(date +%s.%N)
  echo "Blocked after $(echo "$now - $start" | bc -l | xargs printf '%.1f') seconds"
}
