#!/usr/bin/env bash
# Run as root. Creates the dedicated non-root user that runs all containers.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run as root"; exit 1; }

USER_NAME=podguard
if ! id "$USER_NAME" &>/dev/null; then
    useradd -m -s /bin/bash "$USER_NAME"
    echo "Set a password for $USER_NAME:"
    passwd "$USER_NAME"
fi

# Needed for rootless containers (user namespaces)
grep -q "^$USER_NAME:" /etc/subuid || usermod --add-subuids 100000-165535 "$USER_NAME"
grep -q "^$USER_NAME:" /etc/subgid || usermod --add-subgids 100000-165535 "$USER_NAME"

# Keep user services running after logout and start them at boot
loginctl enable-linger "$USER_NAME"

dnf install -y podman container-tools shadow-utils &>/dev/null || dnf install -y podman
echo "User $USER_NAME ready. Linger: $(loginctl show-user $USER_NAME -p Linger)"
