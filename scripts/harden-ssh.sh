#!/usr/bin/env bash
# Switch SSH to key-only login on Ubuntu.
# It refuses to run if the target user has no authorized key, so I can't lock myself out,
# and it tests the new config with `sshd -t` before restarting.
# Usage: sudo ./harden-ssh.sh <admin-user>
set -euo pipefail

ADMIN_USER="${1:-${SUDO_USER:-}}"
CONF_DIR=/etc/ssh/sshd_config.d
DROPIN="$CONF_DIR/50-hardening.conf"

[[ $EUID -eq 0 ]] || { echo "Run with sudo."; exit 1; }
[[ -n "$ADMIN_USER" ]] || { echo "Usage: sudo $0 <admin-user>"; exit 1; }

KEYS="$(getent passwd "$ADMIN_USER" | cut -d: -f6)/.ssh/authorized_keys"
if [[ ! -s "$KEYS" ]]; then
  echo "No key in $KEYS. Add one with ssh-copy-id first, then run this again."
  exit 1
fi

mkdir -p "$CONF_DIR"
[[ -f "$DROPIN" ]] && cp "$DROPIN" "$DROPIN.bak.$(date +%F-%H%M%S)"

cat > "$DROPIN" <<CONF
# Managed by harden-ssh.sh
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
PermitRootLogin no
PermitEmptyPasswords no
MaxAuthTries 3
LoginGraceTime 30
X11Forwarding no
AllowUsers $ADMIN_USER
CONF

if ! sshd -t; then
  echo "sshd config test failed, removing the change."
  rm -f "$DROPIN"
  exit 1
fi

systemctl reload ssh 2>/dev/null || systemctl reload sshd
echo "SSH now accepts keys only, for $ADMIN_USER only."
echo "Keep this session open and test a new login from another terminal before you log out."
