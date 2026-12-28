#!/usr/bin/env bash
# Run from podguard user's cron. Checks services, API health and disk usage; emails on problems.
# Config via environment or edit below.
ALERT_EMAIL="${ALERT_EMAIL:-root@localhost}"
THRESHOLD="${THRESHOLD:-80}"
MOUNT="${MOUNT:-/srv/podguard}"
export XDG_RUNTIME_DIR="/run/user/$(id -u)"

problems=""

for svc in podguard-db podguard-api podguard-web; do
    systemctl --user is-active --quiet "$svc.service" || problems+="Service $svc is not active"$'\n'
done

curl -fs --max-time 5 http://localhost:8080/api/health >/dev/null || problems+="API health endpoint failed"$'\n'

usage=$(df --output=pcent "$MOUNT" | tail -1 | tr -dc '0-9')
[ "${usage:-0}" -ge "$THRESHOLD" ] && problems+="Disk usage on $MOUNT is ${usage}% (threshold ${THRESHOLD}%)"$'\n'

if [ -n "$problems" ]; then
    msg="PodGuard alert on $(hostname) at $(date)"$'\n\n'"$problems"
    echo "$msg" >> "$HOME/podguard-alerts.log"
    if command -v mail >/dev/null; then
        echo "$msg" | mail -s "PodGuard alert: $(hostname)" "$ALERT_EMAIL"
    fi
fi
