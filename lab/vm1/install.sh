#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
ENV_FILE="${LAB_ENV:-$REPO_DIR/lab/lab.env}"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0"
  exit 1
fi

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing $ENV_FILE. Copy lab/lab.env.example to lab/lab.env and edit it."
  exit 1
fi

source "$ENV_FILE"

export DEBIAN_FRONTEND=noninteractive

apt-get update -y
apt-get install -y curl ca-certificates gnupg rsyslog nftables openssh-server gettext-base docker.io
systemctl enable --now rsyslog ssh docker

if docker compose version >/dev/null 2>&1; then
  COMPOSE="docker compose"
else
  apt-get install -y docker-compose-v2 || apt-get install -y docker-compose
  if docker compose version >/dev/null 2>&1; then
    COMPOSE="docker compose"
  else
    COMPOSE="docker-compose"
  fi
fi

if ! apt-cache policy crowdsec | grep -q "packages.crowdsec.net"; then
  curl -fsSL https://install.crowdsec.net | bash
fi
apt-get install -y crowdsec

install -d /var/log/crowdsec-lab/nginx

if [[ -f /etc/crowdsec/acquis.yaml && ! -f /etc/crowdsec/acquis.yaml.orig ]]; then
  cp /etc/crowdsec/acquis.yaml /etc/crowdsec/acquis.yaml.orig
fi
if [[ -f /etc/crowdsec/profiles.yaml && ! -f /etc/crowdsec/profiles.yaml.orig ]]; then
  cp /etc/crowdsec/profiles.yaml /etc/crowdsec/profiles.yaml.orig
fi

install -d /etc/crowdsec/acquis.d /etc/crowdsec/acquis.d.bak
find /etc/crowdsec/acquis.d -maxdepth 1 -name '*.yaml' -exec mv -t /etc/crowdsec/acquis.d.bak {} +

install -m 644 "$SCRIPT_DIR/acquis.yaml" /etc/crowdsec/acquis.yaml
install -m 644 "$SCRIPT_DIR/config.yaml.local" /etc/crowdsec/config.yaml.local
install -m 644 "$REPO_DIR/crowdsec/profiles.yaml" /etc/crowdsec/profiles.yaml
install -m 644 "$REPO_DIR/crowdsec/scenarios/http-flood.yaml" /etc/crowdsec/scenarios/http-flood.yaml

cscli hub update
cscli collections install crowdsecurity/linux crowdsecurity/nginx crowdsecurity/base-http-scenarios crowdsecurity/http-cve

cscli parsers remove crowdsecurity/whitelists --force || true
if cscli parsers list 2>/dev/null | grep -q "crowdsecurity/whitelists"; then
  echo "WARNING: crowdsecurity/whitelists is still installed. Private lab IPs will not be banned."
fi

systemctl restart crowdsec
sleep 3

if ! cscli capi status >/dev/null 2>&1; then
  cscli capi register || true
  systemctl restart crowdsec
fi

apt-get install -y crowdsec-firewall-bouncer-nftables

cscli bouncers delete lab-fw-bouncer >/dev/null 2>&1 || true
API_KEY="$(cscli bouncers add lab-fw-bouncer -o raw)"
API_URL="http://127.0.0.1:8080/"
export API_KEY API_URL
envsubst '${API_KEY} ${API_URL}' < "$REPO_DIR/crowdsec/firewall-bouncer.yaml.tpl" > /etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml
chmod 600 /etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml
systemctl enable crowdsec-firewall-bouncer
systemctl restart crowdsec-firewall-bouncer

(cd "$SCRIPT_DIR" && $COMPOSE up -d)

echo "VM1 ready."
echo "LAPI: http://${VM1_IP}:8080  Web: http://${VM1_IP}/  Rate-limited web: http://${VM1_IP}:8081/"
echo "Next: bash $REPO_DIR/lab/common/verify.sh"
