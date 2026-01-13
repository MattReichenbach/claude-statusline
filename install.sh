#!/bin/bash
# Enhanced Claude Code Statusline - Installer
# Run: curl -fsSL https://raw.githubusercontent.com/artisanautomations/claude-statusline/main/install.sh | bash
# Or:  ./install.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
SCRIPTS_DIR="$CLAUDE_DIR/scripts"
SETTINGS_FILE="$CLAUDE_DIR/settings.json"

echo "Installing Enhanced Claude Code Statusline..."

# Create directories if needed
mkdir -p "$SCRIPTS_DIR"

# Copy the statusline script
if [ -f "$SCRIPT_DIR/enhanced-statusline.sh" ]; then
    # Local install (cloned repo)
    cp "$SCRIPT_DIR/enhanced-statusline.sh" "$SCRIPTS_DIR/"
    cp "$SCRIPT_DIR/5hour-usage.py" "$SCRIPTS_DIR/" 2>/dev/null || true
else
    # Remote install (curl)
    curl -fsSL "https://raw.githubusercontent.com/artisanautomations/claude-statusline/main/enhanced-statusline.sh" \
        -o "$SCRIPTS_DIR/enhanced-statusline.sh"
    curl -fsSL "https://raw.githubusercontent.com/artisanautomations/claude-statusline/main/5hour-usage.py" \
        -o "$SCRIPTS_DIR/5hour-usage.py"
fi

chmod +x "$SCRIPTS_DIR/enhanced-statusline.sh"
chmod +x "$SCRIPTS_DIR/5hour-usage.py" 2>/dev/null || true

# Update settings.json
if [ -f "$SETTINGS_FILE" ]; then
    # Backup existing settings
    cp "$SETTINGS_FILE" "$SETTINGS_FILE.backup"

    # Check if jq is available
    if command -v jq &> /dev/null; then
        # Use jq to merge settings
        jq '.statusLine = {"type": "command", "command": "~/.claude/scripts/enhanced-statusline.sh", "padding": 0}' \
            "$SETTINGS_FILE.backup" > "$SETTINGS_FILE"
    else
        echo "Warning: jq not installed. Please manually add statusLine to $SETTINGS_FILE"
        echo ""
        echo "Add this to your settings.json:"
        echo '  "statusLine": {'
        echo '    "type": "command",'
        echo '    "command": "~/.claude/scripts/enhanced-statusline.sh",'
        echo '    "padding": 0'
        echo '  }'
        exit 0
    fi
else
    # Create new settings file
    cat > "$SETTINGS_FILE" << 'EOF'
{
  "statusLine": {
    "type": "command",
    "command": "~/.claude/scripts/enhanced-statusline.sh",
    "padding": 0
  }
}
EOF
fi

echo ""
echo "Installation complete!"
echo "Restart Claude Code to see your new statusline."
echo ""
echo "The statusline shows:"
echo "  - Model (Opus/Sonnet/Haiku)"
echo "  - Auth type (API or SUB)"
echo "  - 5-hour token usage (subscription mode)"
echo "  - Context window with visual progress bar"
echo "  - Token usage and remaining"
echo "  - Cost (API mode only)"
echo "  - Git branch"
