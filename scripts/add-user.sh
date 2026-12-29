#!/usr/bin/env bash
# Add a user with an SSH key and an optional sudo group.
# Usage: sudo ./add-user.sh <username> <path-to-public-key> [--sudo]
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "Run with sudo."; exit 1; }
USERNAME="${1:-}"; PUBKEY="${2:-}"; SUDO="${3:-}"
[[ -n "$USERNAME" && -f "$PUBKEY" ]] || { echo "Usage: sudo $0 <username> <public-key-file> [--sudo]"; exit 1; }
[[ "$USERNAME" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]] || { echo "Bad username: $USERNAME"; exit 1; }
ssh-keygen -l -f "$PUBKEY" >/dev/null || { echo "$PUBKEY is not a valid public key"; exit 1; }

if id "$USERNAME" >/dev/null 2>&1; then
  echo "$USERNAME already exists, only adding the key."
else
  useradd --create-home --shell /bin/bash "$USERNAME"
  passwd --lock "$USERNAME" >/dev/null   # key login only, no password
fi

home=$(getent passwd "$USERNAME" | cut -d: -f6)
install -d -m 700 -o "$USERNAME" -g "$USERNAME" "$home/.ssh"
touch "$home/.ssh/authorized_keys"
grep -qxF "$(cat "$PUBKEY")" "$home/.ssh/authorized_keys" || cat "$PUBKEY" >> "$home/.ssh/authorized_keys"
chown "$USERNAME:$USERNAME" "$home/.ssh/authorized_keys"
chmod 600 "$home/.ssh/authorized_keys"

if [[ "$SUDO" == "--sudo" ]]; then
  usermod -aG sudo "$USERNAME"
  echo "$USERNAME added to sudo."
fi
echo "Done. $USERNAME can log in with the key in $PUBKEY."
