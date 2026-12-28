#!/usr/bin/env bash
# Run as root. SELinux labelling for container data + firewall rule for the web port.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run as root"; exit 1; }

dnf install -y policycoreutils-python-utils firewalld &>/dev/null || true
systemctl enable --now firewalld

# Allow containers to use the data directory
semanage fcontext -a -t container_file_t '/srv/podguard(/.*)?' 2>/dev/null || \
semanage fcontext -m -t container_file_t '/srv/podguard(/.*)?'
restorecon -Rv /srv/podguard

# Open only the published web port
firewall-cmd --permanent --add-port=8080/tcp
firewall-cmd --reload

echo "SELinux mode: $(getenforce)"
ls -dZ /srv/podguard /srv/podguard/pgdata
firewall-cmd --list-ports
