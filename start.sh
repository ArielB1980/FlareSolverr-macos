#!/usr/bin/env bash
# FlareSolverr launcher for macOS (no Docker required)
# Usage: ./start.sh          - run in foreground
#        ./start.sh --bg     - run in background
#        ./start.sh --stop   - stop background instance

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PIDFILE="$SCRIPT_DIR/.flaresolverr.pid"
LOGFILE="$SCRIPT_DIR/flaresolverr.log"
VENV="$SCRIPT_DIR/.venv"
LAUNCH_AGENT_LABEL="${LAUNCH_AGENT_LABEL:-org.user.FlareSolverr}"
LAUNCH_AGENT_DOMAIN="gui/$(id -u)/$LAUNCH_AGENT_LABEL"

export LOG_LEVEL="${LOG_LEVEL:-info}"
# On macOS without Xvfb, native headless is easy for Cloudflare to block; headed mode works better.
if [[ "$(uname -s)" == "Darwin" ]]; then
  export HEADLESS="${HEADLESS:-false}"
  export DISABLE_MEDIA="${DISABLE_MEDIA:-true}"
else
  export HEADLESS="${HEADLESS:-true}"
  export DISABLE_MEDIA="${DISABLE_MEDIA:-false}"
fi

has_launch_agent() {
    launchctl print "$LAUNCH_AGENT_DOMAIN" >/dev/null 2>&1
}

if [[ ! -d "$VENV" ]]; then
    echo "ERROR: Virtual environment not found at $VENV"
    echo "Run: cd $SCRIPT_DIR && python3 -m venv .venv && .venv/bin/pip install -r requirements.txt"
    exit 1
fi

case "${1:-}" in
    --stop)
        if has_launch_agent; then
            echo "FlareSolverr is managed by LaunchAgent ($LAUNCH_AGENT_LABEL)."
            echo "Sending SIGTERM to LaunchAgent service..."
            launchctl kill SIGTERM "$LAUNCH_AGENT_DOMAIN" >/dev/null 2>&1 || true
            rm -f "$PIDFILE"
            echo "Stop signal sent."
            exit 0
        fi
        if [[ -f "$PIDFILE" ]]; then
            PID=$(cat "$PIDFILE")
            if kill -0 "$PID" 2>/dev/null; then
                echo "Stopping FlareSolverr (PID $PID)..."
                kill "$PID"
                rm -f "$PIDFILE"
                echo "Stopped."
            else
                echo "PID $PID not running. Cleaning up pidfile."
                rm -f "$PIDFILE"
            fi
        else
            echo "No pidfile found. FlareSolverr may not be running."
            # Try to find and kill anyway
            pkill -f "flaresolverr.py" 2>/dev/null && echo "Killed FlareSolverr process." || echo "No process found."
        fi
        ;;
    --bg)
        if has_launch_agent; then
            echo "FlareSolverr is managed by LaunchAgent ($LAUNCH_AGENT_LABEL)."
            echo "Restarting LaunchAgent service..."
            launchctl kickstart -k "$LAUNCH_AGENT_DOMAIN"
            sleep 3
            echo "URL: http://127.0.0.1:8191"
            curl -s "http://127.0.0.1:8191/" 2>/dev/null || echo "(not responding yet)"
            exit 0
        fi
        if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
            echo "FlareSolverr already running (PID $(cat "$PIDFILE"))"
            exit 0
        fi
        echo "Starting FlareSolverr in background..."
        nohup "$VENV/bin/python" "$SCRIPT_DIR/src/flaresolverr.py" > "$LOGFILE" 2>&1 &
        echo $! > "$PIDFILE"
        sleep 3
        if kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
            echo "FlareSolverr started (PID $(cat "$PIDFILE"))"
            echo "Log: $LOGFILE"
            echo "URL: http://127.0.0.1:8191"
        else
            echo "ERROR: FlareSolverr failed to start. Check $LOGFILE"
            rm -f "$PIDFILE"
            exit 1
        fi
        ;;
    --status)
        if has_launch_agent; then
            echo "FlareSolverr is managed by LaunchAgent ($LAUNCH_AGENT_LABEL)."
            curl -s "http://127.0.0.1:8191/" 2>/dev/null || echo "(not responding yet)"
            exit 0
        fi
        if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
            echo "FlareSolverr is running (PID $(cat "$PIDFILE"))"
            curl -s http://127.0.0.1:8191/ 2>/dev/null || echo "(not responding yet)"
        else
            echo "FlareSolverr is not running."
        fi
        ;;
    "")
        if has_launch_agent; then
            echo "FlareSolverr is managed by LaunchAgent ($LAUNCH_AGENT_LABEL)."
            echo "Use: $0 --bg or launchctl kickstart -k $LAUNCH_AGENT_DOMAIN"
            exit 1
        fi
        echo "Starting FlareSolverr in foreground (Ctrl+C to stop)..."
        echo "URL: http://127.0.0.1:8191"
        exec "$VENV/bin/python" "$SCRIPT_DIR/src/flaresolverr.py"
        ;;
    *)
        echo "Usage: $0 [--bg|--stop|--status]"
        echo "  (no args)  Run in foreground"
        echo "  --bg       Run in background"
        echo "  --stop     Stop background instance"
        echo "  --status   Check if running"
        exit 1
        ;;
esac
