#!/usr/bin/env bash
set -uo pipefail

echo "== CAPI status =="
cscli capi status

echo "== community blocklist: number of decisions per origin =="
cscli decisions list --origin CAPI -o raw 2>/dev/null | tail -n +2 | wc -l

echo "== sample of community blocklist =="
cscli decisions list --origin CAPI --limit 10

echo "== local alerts shared as signals =="
cscli alerts list --limit 10

echo "== metrics (LAPI + decisions) =="
cscli metrics show decisions 2>/dev/null || cscli metrics
