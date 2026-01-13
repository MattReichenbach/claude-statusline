# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a custom statusline for Claude Code that displays session information (model, auth type, context window usage, cost, git branch). It's a bash script that receives JSON data from Claude Code via stdin and outputs a formatted status line.

## Architecture

**enhanced-statusline.sh** - The main script that:
1. Reads JSON input from stdin containing session data (`model`, `context_window`, `cost`, `workspace`)
2. Detects auth type (API key vs OAuth subscription) by checking `$ANTHROPIC_API_KEY` env var and `~/.claude/credentials.json`
3. Calculates context usage metrics with 45K reserve for auto-compact
4. Outputs ANSI-colored status line with visual progress bar

**install.sh** / **uninstall.sh** - Manage installation to `~/.claude/scripts/` and update `~/.claude/settings.json` with the `statusLine` configuration.

## Testing Changes

To test the statusline script locally:
```bash
echo '{"model":{"id":"claude-opus-4-5"},"context_window":{"context_window_size":200000,"total_input_tokens":15000}}' | ./enhanced-statusline.sh
```

## Dependencies

- `jq` - Required for JSON parsing and install/uninstall scripts
- `bc` - Used for cost calculations (usually pre-installed)
- `git` - For branch detection
