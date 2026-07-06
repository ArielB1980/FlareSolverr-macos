# FlareSolverr on macOS (local, no Docker)

Personal setup for running FlareSolverr natively on macOS with Jackett/Prowlarr.

Based on [FlareSolverr](https://github.com/FlareSolverr/FlareSolverr) 3.4.6 with local patches and automation.

## Quick start

```bash
cd ~/Documents/FlareSolverr

# Create venv (Python 3.14+ recommended)
uv venv --python /Library/Frameworks/Python.framework/Versions/3.14/bin/python3
uv pip install -r requirements.txt

# Install LaunchAgents (run at login + weekly restart Sundays 03:30)
./scripts/install-macos-launchagents.sh

# Tune Jackett / Prowlarr FlareSolverr settings
./scripts/configure-clients.sh
```

Service URL: `http://127.0.0.1:8191`

Logs: `~/Library/Logs/FlareSolverr/flaresolverr.log`

## Scripts

| Script | Purpose |
|--------|---------|
| `start.sh` | Foreground/background control (delegates to LaunchAgent when installed) |
| `scripts/install-macos-launchagents.sh` | Install main + weekly-restart LaunchAgents |
| `scripts/configure-clients.sh` | Tune Jackett cache/timeout and Prowlarr proxy timeout |
| `scripts/jackett_flaresolverr_tune.py` | Jackett `ServerConfig.json` FlareSolverr settings |
| `scripts/prowlarr_flaresolverr_timeout.py` | Prowlarr DB FlareSolverr request timeout |
| `FlareSolverrStartAtLogin.command` | Double-click / Login Items helper |

## Environment (LaunchAgent defaults)

- `HEADLESS=false` — headed Chrome passes Cloudflare more reliably on macOS
- `DISABLE_MEDIA=true` — block images/CSS/fonts during solves
- `LOG_LEVEL=info`

Override in `~/Library/LaunchAgents/org.user.FlareSolverr.plist` if needed.

## Local patches

- **Solve lock** — serialize browser solves to prevent overlapping Chrome sessions
- **Xvfb fallback** — native headless when Xvfb is unavailable
- **User-agent fix** — handle null `navigator.userAgent` in headless builds
- **Slow-request warning** — log hint when solves exceed 55s (*arr timeout guidance)
- **`DEFAULT_MAX_TIMEOUT_MS`** — optional env override for default `maxTimeout`

## Rebuild venv after Python upgrade

If Homebrew/system Python moves, the LaunchAgent will fail (exit 78). Rebuild:

```bash
cd ~/Documents/FlareSolverr
rm -rf .venv
uv venv --python /Library/Frameworks/Python.framework/Versions/3.14/bin/python3
uv pip install -r requirements.txt
./scripts/install-macos-launchagents.sh
```

## Jackett notes

- FlareSolverr URL: `http://127.0.0.1:8191`
- Recommended `FlareSolverrMaxTimeout`: `180000` ms
- Recommended `CacheTtl`: `14400` s (4h) to reduce Cloudflare/rate-limit hits
- **The Pirate Bay** uses `apibay.org` directly (not FlareSolverr). Rate limits (Cloudflare 1200) are upstream — increase cache TTL and reduce RSS frequency.
