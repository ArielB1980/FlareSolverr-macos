#!/usr/bin/env python3
"""
Tune Jackett for FlareSolverr: timeout, cache TTL, and URL.

Typical config path on macOS:
  ~/Library/Application Support/Jackett/ServerConfig.json

Usage:
  python3 scripts/jackett_flaresolverr_tune.py
  python3 scripts/jackett_flaresolverr_tune.py /path/to/ServerConfig.json
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from pathlib import Path


def default_config_path() -> Path:
    return Path.home() / "Library/Application Support/Jackett/ServerConfig.json"


def main() -> int:
    p = argparse.ArgumentParser(description="Tune Jackett FlareSolverr settings.")
    p.add_argument(
        "config",
        nargs="?",
        default=str(default_config_path()),
        help="Path to ServerConfig.json",
    )
    p.add_argument(
        "--timeout-ms",
        type=int,
        default=180000,
        help="FlareSolverrMaxTimeout in ms (default: 180000)",
    )
    p.add_argument(
        "--cache-ttl",
        type=int,
        default=7200,
        help="CacheTtl in seconds (default: 7200 = 2h, fewer Cloudflare solves)",
    )
    p.add_argument(
        "--url",
        default="http://127.0.0.1:8191",
        help="FlareSolverrUrl (default: http://127.0.0.1:8191)",
    )
    args = p.parse_args()

    path = Path(os.path.expanduser(args.config))
    if not path.is_file():
        print(f"Config not found: {path}", file=sys.stderr)
        return 1

    with path.open(encoding="utf-8") as f:
        data = json.load(f)

    changes: list[str] = []

    def set_key(key: str, value) -> None:
        if data.get(key) != value:
            data[key] = value
            changes.append(f"{key} -> {value!r}")

    set_key("FlareSolverrUrl", args.url.rstrip("/"))
    set_key("FlareSolverrMaxTimeout", args.timeout_ms)
    set_key("CacheTtl", args.cache_ttl)

    if not changes:
        print(f"No changes needed in {path}")
        return 0

    backup = path.with_suffix(path.suffix + ".bak")
    backup.write_text(path.read_text(encoding="utf-8"), encoding="utf-8")
    with path.open("w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)
        f.write("\n")

    print(f"Updated {path} (backup: {backup.name})")
    for line in changes:
        print(f"  {line}")
    print("Restart Jackett for changes to take effect.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
