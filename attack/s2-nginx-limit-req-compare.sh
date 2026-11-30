#!/usr/bin/env bash
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

TARGET="${1:-${VM1_IP:-}}"
if [[ -z "$TARGET" ]]; then
  echo "Usage: $0 <target-ip>"
  exit 1
fi

require_tool curl

echo "Sending 200 requests to nginx limit_req on port 8081"
for i in $(seq 1 200); do
  curl -s -o /dev/null -w "%{http_code}\n" "http://$TARGET:8081/"
done | sort | uniq -c
