#!/usr/bin/env python3
"""
Calculate Claude Code token usage in the last 5 hours.
Reads JSONL files from ~/.claude/projects/
"""

import json
import os
import sys
from datetime import datetime, timezone, timedelta
from pathlib import Path

WINDOW_HOURS = 5
CLAUDE_DIR = Path.home() / ".claude" / "projects"

def parse_timestamp(ts_str):
    """Parse ISO timestamp string to datetime."""
    try:
        # Handle various ISO formats
        ts_str = ts_str.replace("Z", "+00:00")
        return datetime.fromisoformat(ts_str)
    except:
        return None

def get_usage_from_file(filepath, cutoff_time):
    """Extract token usage from a JSONL file for entries after cutoff_time.
    Returns (tokens, oldest_timestamp) tuple.
    """
    tokens = 0
    oldest_ts = None
    try:
        with open(filepath, 'r') as f:
            for line in f:
                line = line.strip()
                if not line:
                    continue
                try:
                    entry = json.loads(line)

                    # Check timestamp
                    ts_str = entry.get("timestamp")
                    if not ts_str:
                        continue

                    ts = parse_timestamp(ts_str)
                    if not ts or ts < cutoff_time:
                        continue

                    # Extract usage from message
                    message = entry.get("message", {})
                    usage = message.get("usage", {})

                    if usage:
                        entry_tokens = (
                            usage.get("input_tokens", 0) +
                            usage.get("output_tokens", 0) +
                            usage.get("cache_creation_input_tokens", 0)
                        )
                        if entry_tokens > 0:
                            tokens += entry_tokens
                            # Track oldest entry with tokens
                            if oldest_ts is None or ts < oldest_ts:
                                oldest_ts = ts

                except json.JSONDecodeError:
                    continue
    except (IOError, OSError):
        pass

    return tokens, oldest_ts

def main():
    now = datetime.now(timezone.utc)
    cutoff_time = now - timedelta(hours=WINDOW_HOURS)

    total_tokens = 0
    oldest_entry_ts = None

    if not CLAUDE_DIR.exists():
        print(json.dumps({"tokens": 0, "reset_minutes": 0}))
        return

    # Find all JSONL files
    for jsonl_file in CLAUDE_DIR.rglob("*.jsonl"):
        # Quick check: skip files not modified in last 5 hours
        try:
            mtime = datetime.fromtimestamp(jsonl_file.stat().st_mtime, tz=timezone.utc)
            if mtime < cutoff_time:
                continue
        except:
            continue

        tokens, oldest_ts = get_usage_from_file(jsonl_file, cutoff_time)
        total_tokens += tokens

        if oldest_ts is not None:
            if oldest_entry_ts is None or oldest_ts < oldest_entry_ts:
                oldest_entry_ts = oldest_ts

    # Calculate reset time (when oldest tokens in window expire)
    if oldest_entry_ts is not None:
        # Oldest tokens expire 5 hours after they were created
        reset_time = oldest_entry_ts + timedelta(hours=WINDOW_HOURS)
        reset_minutes = max(0, int((reset_time - now).total_seconds() / 60))
    else:
        reset_minutes = 0

    output = {
        "tokens": total_tokens,
        "reset_minutes": reset_minutes,
        "window_hours": WINDOW_HOURS
    }

    print(json.dumps(output))

if __name__ == "__main__":
    main()
