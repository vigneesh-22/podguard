#!/usr/bin/env bash
# Run as the 'podguard' user (not root), from the project folder:
#   su - podguard ; cd podguard ; ./scripts/04-deploy.sh
set -euo pipefail
[ "$(id -u)" -ne 0 ] || { echo "Run as the podguard user, not root"; exit 1; }
cd "$(dirname "$0")/.."

# Postgres runs as uid 999 inside the container; map ownership into the user namespace
podman unshare chown -R 999:999 /srv/podguard/pgdata

# Database password as a Podman secret (never stored in the repo)
if ! podman secret exists podguard_db_password; then
    read -r -s -p "Choose a database password: " PW; echo
    printf '%s' "$PW" | podman secret create podguard_db_password -
fi

podman build -t localhost/podguard-api:1.0 app/api
podman build -t localhost/podguard-web:1.0 app/web

mkdir -p ~/.config/containers/systemd
cp quadlet/* ~/.config/containers/systemd/
systemctl --user daemon-reload
systemctl --user enable --now podguard-web.service   # pulls in api and db

sleep 8
systemctl --user --no-pager status podguard-db podguard-api podguard-web | grep -E "●|Active"
echo "Open: http://<server-ip>:8080"
