#!/usr/bin/env bash
set -uo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: sudo $0 <scenario-name> [output-root]"
  exit 1
fi

SCENARIO="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${2:-$SCRIPT_DIR/../../evidence}"
OUT="$ROOT/$SCENARIO/$(date +%Y%m%d-%H%M%S)"

mkdir -p "$OUT"

cscli alerts list -o human > "$OUT/alerts.txt" 2>&1
cscli alerts list -o json > "$OUT/alerts.json" 2>&1
cscli decisions list -o human > "$OUT/decisions.txt" 2>&1
cscli decisions list --origin CAPI -o human > "$OUT/decisions-capi.txt" 2>&1
cscli metrics > "$OUT/metrics.txt" 2>&1
cscli bouncers list > "$OUT/bouncers.txt" 2>&1
cscli machines list > "$OUT/machines.txt" 2>&1
cscli capi status > "$OUT/capi-status.txt" 2>&1
nft list ruleset > "$OUT/nft-ruleset.txt" 2>&1
journalctl -u crowdsec --no-pager -n 100 > "$OUT/crowdsec-journal.txt" 2>&1
tail -n 100 /var/log/auth.log > "$OUT/auth-log-tail.txt" 2>&1
tail -n 100 /var/log/crowdsec-lab/nginx/access.log > "$OUT/nginx-access-tail.txt" 2>&1

echo "Saved to $OUT"
