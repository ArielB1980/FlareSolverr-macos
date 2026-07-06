#!/usr/bin/env python3
"""
Raise Prowlarr's FlareSolverr indexer-proxy Request Timeout (fixes HttpClient 60s cancel).

Stop Prowlarr before running. Typical DB paths:
  Docker: /config/prowlarr.db (inside the container volume)
  Linux:  ~/.config/Prowlarr/prowlarr.db
  macOS:  ~/Library/Application Support/Prowlarr/prowlarr.db

Usage:
  python3 scripts/prowlarr_flaresolverr_timeout.py /path/to/prowlarr.db
  python3 scripts/prowlarr_flaresolverr_timeout.py /path/to/prowlarr.db 180
"""

from __future__ import annotations

import argparse
import json
import sqlite3
import sys


def _set_request_timeout(settings_obj: dict, seconds: int) -> bool:
    for key in ("requestTimeout", "RequestTimeout"):
        if key in settings_obj:
            try:
                cur = int(settings_obj[key])
            except (TypeError, ValueError):
                cur = -1
            if cur != seconds:
                settings_obj[key] = seconds
                return True
            return False
    settings_obj["requestTimeout"] = seconds
    return True


def main() -> int:
    p = argparse.ArgumentParser(description="Set Prowlarr FlareSolverr proxy Request Timeout (seconds).")
    p.add_argument("database", help="Path to prowlarr.db")
    p.add_argument("seconds", nargs="?", type=int, default=120, help="Request timeout (default: 120)")
    args = p.parse_args()
    sec = args.seconds
    if not (1 <= sec <= 180):
        print("seconds must be between 1 and 180 (Prowlarr validator).", file=sys.stderr)
        return 2

    try:
        conn = sqlite3.connect(args.database)
    except sqlite3.Error as e:
        print(f"Cannot open database: {e}", file=sys.stderr)
        return 1

    cur = conn.cursor()
    try:
        cur.execute(
            "SELECT Id, Name, Implementation, Settings FROM IndexerProxies WHERE Implementation LIKE ?",
            ("%FlareSolverr%",),
        )
        rows = cur.fetchall()
    except sqlite3.Error as e:
        print(f"Query failed (wrong file or schema): {e}", file=sys.stderr)
        conn.close()
        return 1

    if not rows:
        print("No FlareSolverr indexer proxy found. Add it in Prowlarr first (Settings → Indexers → Indexer Proxies).", file=sys.stderr)
        conn.close()
        return 1

    updated = 0
    for row_id, name, impl, settings_raw in rows:
        if not settings_raw:
            print(f"Id={row_id} ({name}): empty Settings, skipped.", file=sys.stderr)
            continue
        try:
            data = json.loads(settings_raw)
        except json.JSONDecodeError as e:
            print(f"Id={row_id} ({name}): invalid JSON in Settings: {e}", file=sys.stderr)
            continue
        if not isinstance(data, dict):
            print(f"Id={row_id} ({name}): Settings is not a JSON object, skipped.", file=sys.stderr)
            continue
        if _set_request_timeout(data, sec):
            new_raw = json.dumps(data, separators=(",", ":"))
            cur.execute("UPDATE IndexerProxies SET Settings = ? WHERE Id = ?", (new_raw, row_id))
            print(f"Updated Id={row_id} ({name!r}, {impl}): requestTimeout -> {sec}s")
            updated += 1
        else:
            print(f"Id={row_id} ({name!r}): already requestTimeout={sec}s")

    conn.commit()
    conn.close()
    if updated:
        print(f"Done. Restart Prowlarr. HttpClient timeout will be ~{sec + 5}s (RequestTimeout + 5 in Prowlarr).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
