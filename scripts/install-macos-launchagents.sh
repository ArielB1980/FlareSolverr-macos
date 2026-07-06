#!/usr/bin/env bash
# Install FlareSolverr LaunchAgents (main service + weekly restart).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
UID_NUM="$(id -u)"
HOME_DIR="${HOME:-$(eval echo ~$USER)}"
USER_NAME="${USER:-$(id -un)}"
LABEL="${LAUNCH_AGENT_LABEL:-org.user.FlareSolverr}"
RESTART_LABEL="${LABEL}.weekly-restart"
AGENTS_DIR="$HOME_DIR/Library/LaunchAgents"
LOG_DIR="$HOME_DIR/Library/Logs/FlareSolverr"
DOMAIN="gui/$UID_NUM/$LABEL"
RESTART_DOMAIN="gui/$UID_NUM/$RESTART_LABEL"

mkdir -p "$AGENTS_DIR" "$LOG_DIR"

PYTHON_VER="$("$ROOT/.venv/bin/python" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
CERT="$ROOT/.venv/lib/python$PYTHON_VER/site-packages/certifi/cacert.pem"
if [[ ! -f "$CERT" ]]; then
    echo "ERROR: certifi bundle not found at $CERT (run: uv pip install -r requirements.txt)" >&2
    exit 1
fi

render_plist() {
    local src="$1"
    local dest="$2"
    sed \
        -e "s|__ROOT__|$ROOT|g" \
        -e "s|__HOME__|$HOME_DIR|g" \
        -e "s|__USER__|$USER_NAME|g" \
        -e "s|__UID__|$UID_NUM|g" \
        -e "s|__CERT__|$CERT|g" \
        "$src" > "$dest"
}

render_plist "$ROOT/launchd/org.user.FlareSolverr.plist" "$AGENTS_DIR/$LABEL.plist"
render_plist "$ROOT/launchd/org.user.FlareSolverr.weekly-restart.plist" "$AGENTS_DIR/$RESTART_LABEL.plist"

if launchctl print "$DOMAIN" >/dev/null 2>&1; then
    launchctl bootout "$DOMAIN" 2>/dev/null || true
fi
if launchctl print "$RESTART_DOMAIN" >/dev/null 2>&1; then
    launchctl bootout "$RESTART_DOMAIN" 2>/dev/null || true
fi

launchctl bootstrap "gui/$UID_NUM" "$AGENTS_DIR/$LABEL.plist"
launchctl bootstrap "gui/$UID_NUM" "$AGENTS_DIR/$RESTART_LABEL.plist"
launchctl kickstart -k "$DOMAIN"

echo "Installed:"
echo "  $AGENTS_DIR/$LABEL.plist"
echo "  $AGENTS_DIR/$RESTART_LABEL.plist"
echo "Logs:"
echo "  $LOG_DIR/flaresolverr.log"
echo "  $LOG_DIR/weekly-restart.log"
echo "Weekly restart: Sundays at 03:30 (before typical *arr RSS syncs)."
sleep 3
curl -s "http://127.0.0.1:8191/" 2>/dev/null || echo "(FlareSolverr not responding yet)"
