#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0 <fail2ban|crowdsec>"
  exit 1
fi

case "${1:-}" in
  fail2ban)
    apt-get install -y fail2ban
    systemctl stop crowdsec-firewall-bouncer
    install -m 644 "$SCRIPT_DIR/jail.local" /etc/fail2ban/jail.local
    systemctl enable --now fail2ban
    systemctl restart fail2ban
    fail2ban-client unban --all >/dev/null 2>&1 || true
    cscli decisions delete --origin crowdsec >/dev/null 2>&1 || true
    echo "Active engine: fail2ban (CrowdSec bouncer stopped)"
    ;;
  crowdsec)
    systemctl stop fail2ban
    fail2ban-client unban --all >/dev/null 2>&1 || true
    cscli decisions delete --origin crowdsec >/dev/null 2>&1 || true
    systemctl start crowdsec-firewall-bouncer
    echo "Active engine: crowdsec"
    ;;
  *)
    echo "Usage: sudo $0 <fail2ban|crowdsec>"
    exit 1
    ;;
esac
