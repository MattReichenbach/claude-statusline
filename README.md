# Enhanced Claude Code Statusline

A custom statusline for [Claude Code](https://claude.ai/claude-code) that displays useful session information at a glance.

```
v2.1.6 | Opus | SUB | 5h:1.2M (3h15m) | ████░░░░░░ 15K/200K (7%) [140K left] | main
```

> Colors in terminal: version (dim), model (cyan), auth (green), 5h usage (green/yellow/red), context bar (green/yellow/red), git branch (blue)

## What It Shows

- **Version** - Claude Code version (with `*` if update available)
- **Model** - Current model (Opus, Sonnet, or Haiku)
- **Auth Type** - API (using API key) or SUB (Claude subscription)
- **5-Hour Usage** - Token usage in rolling 5-hour window (subscription mode only)
- **Context Window** - Visual progress bar showing usage
- **Token Count** - Current tokens / total context size
- **Remaining** - Usable tokens left before auto-compact
- **Cost** - Session cost in USD (API mode only)
- **Git Branch** - Current branch when in a git repo

## Installation

### Option 1: Clone and Install

```bash
git clone https://github.com/artisanautomations/claude-statusline.git
cd claude-statusline
./install.sh
```

### Option 2: Quick Install (curl)

```bash
curl -fsSL https://raw.githubusercontent.com/artisanautomations/claude-statusline/main/install.sh | bash
```

### Manual Installation

1. Copy `enhanced-statusline.sh` to `~/.claude/scripts/`
2. Make it executable: `chmod +x ~/.claude/scripts/enhanced-statusline.sh`
3. Add to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/scripts/enhanced-statusline.sh",
    "padding": 0
  }
}
```

4. Restart Claude Code

## Uninstall

```bash
./uninstall.sh
```

Or manually remove the script and `statusLine` key from settings.json.

## Requirements

- Claude Code CLI
- `jq` (for install script, optional for manual install)
- `bc` (usually pre-installed on macOS/Linux)
- `python3` (for 5-hour usage tracking, optional)
- `npm` (for update checking, optional)

## Color Coding

- **Version**: Yellow `*` indicates update available
- **Context bar**: Green (<60%), Yellow (60-80%), Red (>80%)
- **5-hour usage**: Green (<60%), Yellow (60-80%), Red (>80%) of ~5M limit
- **Auth type**: Green (subscription), Yellow (API key)

## License

MIT License - feel free to modify and share.
