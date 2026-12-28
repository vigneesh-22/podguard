#!/usr/bin/env bash
# Run as the podguard user. Runs the health check every 5 minutes.
set -euo pipefail
SCRIPT="$(cd "$(dirname "$0")" && pwd)/healthcheck.sh"
chmod +x "$SCRIPT"
( crontab -l 2>/dev/null | grep -v healthcheck.sh ; echo "*/5 * * * * ALERT_EMAIL=${1:-root@localhost} $SCRIPT" ) | crontab -
crontab -l
