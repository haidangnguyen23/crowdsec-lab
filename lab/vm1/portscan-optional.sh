#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0"
  exit 1
fi

cscli collections install crowdsecurity/iptables

nft add table inet lab_portscan 2>/dev/null || true
nft add chain inet lab_portscan input '{ type filter hook input priority -5 ; policy accept ; }' 2>/dev/null || true
nft flush chain inet lab_portscan input
nft add rule inet lab_portscan input ct state new tcp flags syn log prefix '"lab-portscan "'

install -d /etc/crowdsec/acquis.d
cat > /etc/crowdsec/acquis.d/kernel-log.yaml <<'EOF'
filenames:
  - /var/log/kern.log
labels:
  type: syslog
EOF

systemctl restart crowdsec
echo "Optional port-scan detection enabled. Not validated against all CrowdSec versions; verify with: nmap -p 1-1000 <VM1_IP> then cscli alerts list"
