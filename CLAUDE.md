# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a custom statusline for Claude Code that displays session information (model, auth type, context window usage, cost, git branch). It's a bash script that receives JSON data from Claude Code via stdin and outputs a formatted status line.

## Architecture

**enhanced-statusline.sh** - The main script that:
1. Reads JSON input from stdin containing session data (`version`, `model`, `context_window`, `cost`, `workspace`)
2. Checks for updates via `npm view @anthropic-ai/claude-code version` (cached hourly in `~/.claude/latest-version-cache`)
3. Detects auth type (API key vs OAuth subscription) by checking `$ANTHROPIC_API_KEY` env var and `~/.claude/credentials.json`
4. Calculates context usage metrics with 45K reserve for auto-compact
5. Calls `5hour-usage.py` for subscription mode 5-hour window tracking
6. Outputs ANSI-colored status line with visual progress bar

**5hour-usage.py** - Python helper that:
1. Scans JSONL files in `~/.claude/projects/` (session transcripts)
2. Filters entries from the last 5 hours by timestamp
3. Sums `input_tokens`, `output_tokens`, and `cache_creation_input_tokens`
4. Returns JSON with total tokens for the rolling window

**install.sh** / **uninstall.sh** - Manage installation to `~/.claude/scripts/` and update `~/.claude/settings.json` with the `statusLine` configuration.

## Testing Changes

To test the statusline script locally:
```bash
echo '{"version":"2.1.6","model":{"id":"claude-opus-4-5"},"context_window":{"context_window_size":200000,"total_input_tokens":15000}}' | ./enhanced-statusline.sh
```

To test 5-hour usage calculation:
```bash
python3 ./5hour-usage.py
```

## Dependencies

- `jq` - Required for JSON parsing and install/uninstall scripts
- `bc` - Used for cost calculations (usually pre-installed)
- `git` - For branch detection
- `python3` - For 5-hour usage tracking (optional, gracefully degrades)
- `npm` - For update checking (optional, gracefully degrades)
