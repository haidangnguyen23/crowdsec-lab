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
apt-get install -y curl ca-certificates gnupg rsyslog nftables openssh-server gettext-base
systemctl enable --now rsyslog ssh

if ! apt-cache policy crowdsec | grep -q "packages.crowdsec.net"; then
  curl -fsSL https://install.crowdsec.net | bash
fi
apt-get install -y crowdsec

if [[ -f /etc/crowdsec/acquis.yaml && ! -f /etc/crowdsec/acquis.yaml.orig ]]; then
  cp /etc/crowdsec/acquis.yaml /etc/crowdsec/acquis.yaml.orig
fi

install -d /etc/crowdsec/acquis.d /etc/crowdsec/acquis.d.bak
find /etc/crowdsec/acquis.d -maxdepth 1 -name '*.yaml' -exec mv -t /etc/crowdsec/acquis.d.bak {} +

install -m 644 "$SCRIPT_DIR/acquis.yaml" /etc/crowdsec/acquis.yaml
install -m 644 "$SCRIPT_DIR/config.yaml.local" /etc/crowdsec/config.yaml.local

cscli hub update
cscli collections install crowdsecurity/linux

cscli parsers remove crowdsecurity/whitelists --force || true
if cscli parsers list 2>/dev/null | grep -q "crowdsecurity/whitelists"; then
  echo "WARNING: crowdsecurity/whitelists is still installed. Private lab IPs will not be banned."
fi

systemctl stop crowdsec

if ! grep -q "$VM1_IP" /etc/crowdsec/local_api_credentials.yaml 2>/dev/null; then
  cscli lapi register -u "http://${VM1_IP}:8080" --machine "${VM2_MACHINE_NAME}"
  echo "Registered. On VM1 run: sudo bash lab/vm1/enroll-vm2.sh ${VM2_MACHINE_NAME}"
  echo "Then set BOUNCER_KEY in lab/lab.env and run this script again."
fi

if [[ -z "${BOUNCER_KEY:-}" ]]; then
  exit 0
fi

systemctl restart crowdsec
sleep 3
cscli lapi status

apt-get install -y crowdsec-firewall-bouncer-nftables

API_KEY="$BOUNCER_KEY"
API_URL="http://${VM1_IP}:8080/"
export API_KEY API_URL
envsubst '${API_KEY} ${API_URL}' < "$REPO_DIR/crowdsec/firewall-bouncer.yaml.tpl" > /etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml
chmod 600 /etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml
systemctl enable crowdsec-firewall-bouncer
systemctl restart crowdsec-firewall-bouncer

echo "VM2 ready. Agent reports to http://${VM1_IP}:8080 and the bouncer pulls decisions from it."
