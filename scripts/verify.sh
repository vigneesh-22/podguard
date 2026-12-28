#!/usr/bin/env bash
# Quick evidence collector: run as podguard user, paste output into docs/ screenshots/notes.
echo "== Containers =="; podman ps
echo "== User services =="; systemctl --user --no-pager list-units 'podguard-*'
echo "== API health =="; curl -s localhost:8080/api/health; echo
echo "== Storage =="; df -h /srv/podguard; grep podguard /etc/fstab
echo "== SELinux =="; getenforce; ls -dZ /srv/podguard/pgdata
echo "== Firewall =="; firewall-cmd --list-ports 2>/dev/null || echo "(run firewall-cmd as root)"
echo "== Rootless check (should NOT be 0) =="; id -u
