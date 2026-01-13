# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - 2025-01-13

### Added
- Version display at start of statusline
- Update indicator (`*`) when new Claude Code version available via npm
- Hourly caching for update checks to avoid slowdown
- 5-hour rolling window token usage tracking for subscription users
- Reset time countdown showing when oldest tokens expire
- `5hour-usage.py` helper script for parsing JSONL transcripts
- Debug mode (`STATUSLINE_DEBUG=1`) to capture raw JSON input
- `CLAUDE.md` for Claude Code guidance

### Features
- Model name display (Opus/Sonnet/Haiku)
- Auth type detection (API key vs Subscription)
- Context window visual progress bar
- Token count and remaining tokens (with 45K auto-compact reserve)
- Session cost display (API mode only)
- Git branch display
- Color coding for usage levels (green/yellow/red)

### Installation
- Install via `curl` or git clone
- Automatic `settings.json` configuration
- Clean uninstall script
