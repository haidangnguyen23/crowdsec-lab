#!/usr/bin/env bash
set -uo pipefail

SAMPLES="${1:-10}"
INTERVAL="${2:-2}"

echo "process,avg_cpu_percent,avg_rss_mb"

for NAME in crowdsec fail2ban-server crowdsec-firewall-bouncer; do
  TOTAL_CPU=0
  TOTAL_RSS=0
  COUNT=0
  for _ in $(seq 1 "$SAMPLES"); do
    LINE="$(ps -C "$NAME" -o pcpu=,rss= 2>/dev/null | awk '{c+=$1; r+=$2} END {print c, r}')"
    if [[ -n "${LINE// }" ]]; then
      CPU="$(echo "$LINE" | awk '{print $1}')"
      RSS="$(echo "$LINE" | awk '{print $2}')"
      TOTAL_CPU="$(echo "$TOTAL_CPU + $CPU" | bc -l)"
      TOTAL_RSS="$(echo "$TOTAL_RSS + $RSS" | bc -l)"
      COUNT=$((COUNT + 1))
    fi
    sleep "$INTERVAL"
  done
  if [[ $COUNT -gt 0 ]]; then
    printf "%s,%.1f,%.1f\n" "$NAME" "$(echo "$TOTAL_CPU / $COUNT" | bc -l)" "$(echo "$TOTAL_RSS / $COUNT / 1024" | bc -l)"
  else
    echo "$NAME,not-running,not-running"
  fi
done
