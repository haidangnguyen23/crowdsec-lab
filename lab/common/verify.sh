#!/usr/bin/env bash
set -uo pipefail

echo "== crowdsec service =="
systemctl is-active crowdsec
systemctl is-active crowdsec-firewall-bouncer

echo "== version =="
cscli version 2>&1 | head -n 3

echo "== whitelist parser (must be absent for private lab IPs) =="
if cscli parsers list 2>/dev/null | grep -q "crowdsecurity/whitelists"; then
  echo "PRESENT - private IPs are whitelisted"
else
  echo "absent - OK"
fi

echo "== collections =="
cscli collections list

echo "== data sources =="
cscli metrics show acquisition 2>/dev/null || cscli metrics | sed -n '1,30p'

echo "== bouncers =="
cscli bouncers list

echo "== machines =="
cscli machines list

echo "== CAPI =="
cscli capi status

echo "== decisions =="
cscli decisions list

echo "== nftables crowdsec table =="
nft list tables | grep crowdsec || echo "no crowdsec table"
