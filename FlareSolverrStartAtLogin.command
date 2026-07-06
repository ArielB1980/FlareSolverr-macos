#!/bin/bash
# Double-click or add to System Settings → General → Login Items → Open at Login.
# Uses the LaunchAgent-managed service.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
export HOME="${HOME:-$(eval echo ~$USER)}"
LABEL="${LAUNCH_AGENT_LABEL:-org.user.FlareSolverr}"
DOMAIN="gui/$(id -u)/$LABEL"
if launchctl print "$DOMAIN" >/dev/null 2>&1; then
  launchctl kickstart -k "$DOMAIN"
else
  launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/$LABEL.plist"
  launchctl kickstart -k "$DOMAIN"
fi
sleep 2
curl -s "http://127.0.0.1:8191/" 2>/dev/null || echo "(not responding yet)"
exit 0
