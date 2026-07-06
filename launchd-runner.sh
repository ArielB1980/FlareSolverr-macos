#!/usr/bin/env bash
# LaunchAgent entrypoint: stable env + unbuffered logs for launchd.
set -euo pipefail
ROOT="/Users/arielbarack/Documents/FlareSolverr"
cd "$ROOT"
export HOME="${HOME:-/Users/arielbarack}"
export USER="${USER:-arielbarack}"
export LOGNAME="${LOGNAME:-arielbarack}"
export TMPDIR="${TMPDIR:-/tmp}"
export LANG="${LANG:-en_US.UTF-8}"
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"
export LOG_LEVEL="${LOG_LEVEL:-info}"
# Headed Chrome passes Cloudflare more reliably than native headless when Xvfb is unavailable (typical on macOS).
export HEADLESS="${HEADLESS:-false}"
export DISABLE_MEDIA="${DISABLE_MEDIA:-true}"
PY_VER="$("$ROOT/.venv/bin/python" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
CERT="$ROOT/.venv/lib/python${PY_VER}/site-packages/certifi/cacert.pem"
export SSL_CERT_FILE="$CERT"
export REQUESTS_CA_BUNDLE="$CERT"
export CURL_CA_BUNDLE="$CERT"
exec "$ROOT/.venv/bin/python" -u "$ROOT/src/flaresolverr.py"
