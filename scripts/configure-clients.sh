#!/usr/bin/env bash
# Apply FlareSolverr-related settings for local Jackett and Prowlarr (if present).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PYTHON="${PYTHON:-$ROOT/.venv/bin/python}"
if [[ ! -x "$PYTHON" ]]; then
  PYTHON=python3
fi

echo "=== Jackett ==="
JACKETT_CFG="$HOME/Library/Application Support/Jackett/ServerConfig.json"
if [[ -f "$JACKETT_CFG" ]]; then
  "$PYTHON" "$ROOT/scripts/jackett_flaresolverr_tune.py" "$JACKETT_CFG"
else
  echo "No Jackett config at $JACKETT_CFG (skipped)."
fi

echo
echo "=== Prowlarr ==="
PROWLARR_DB="$HOME/Library/Application Support/Prowlarr/prowlarr.db"
if [[ ! -f "$PROWLARR_DB" ]]; then
  PROWLARR_DB="$HOME/.config/Prowlarr/prowlarr.db"
fi
if [[ -f "$PROWLARR_DB" ]]; then
  if pgrep -f '[Pp]rowlarr' >/dev/null 2>&1; then
    echo "Prowlarr is running — stop it first, then re-run this script."
  else
    "$PYTHON" "$ROOT/scripts/prowlarr_flaresolverr_timeout.py" "$PROWLARR_DB" 180
  fi
else
  echo "No prowlarr.db found (skipped)."
fi
